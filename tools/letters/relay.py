"""Optional, self-hosted exchange for Between Shelves note codes."""
import argparse
import hashlib
import re
import sqlite3
from contextlib import closing
from urllib.parse import parse_qs
from wsgiref.simple_server import make_server, WSGIRequestHandler

PAGE = """<!doctype html><html lang="ru"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Между полок · Обмен записками</title>
<style>body{background:#fff1d2;color:#362324;max-width:30em;margin:3em auto;
padding:0 1em;font:1.15em/1.55 Georgia,serif}button,input,code{font:1em monospace;
padding:.6em;border-radius:.5em;max-width:95%}button{background:#205349;
color:white;margin:.5em 0}code{background:white}h1{color:#205349}</style>
<h1>Записки в книгах</h1>
<p role="status">{status}</p>
<p>В игре откройте «Мой день → Записки → Обмен» и скопируйте код.
В нём хранятся номер книги и два фрагмента записки. Не вставляйте код сохранения.</p>
<form action="/notes" method="post">
<label>Код записки<br><input name="code" maxlength="17" required autocomplete="off"></label>
<button>Передать на проверку</button></form>
<h2>Прочитать записку</h2>
<p>Скопируйте полученный код и в игре нажмите «Принять из буфера».</p>
<form action="/random"><label>Том от 1 до 350<br>
<input type="number" min="1" max="350" name="book" required></label>
<button>Найти записку</button></form></html>"""


def valid(code):
    if not re.fullmatch(r"L70-[0-9]{3}-[0-5]{2}-[0-9a-f]{6}", code):
        return False
    checksum = hashlib.sha256(code[:10].encode("ascii")).hexdigest()[:6]
    return int(code[4:7]) < 350 and checksum == code[11:]


def connect(path):
    db = sqlite3.connect(path)
    db.execute("""CREATE TABLE IF NOT EXISTS notes (
                  code TEXT PRIMARY KEY, book INTEGER, state INTEGER DEFAULT 0)""")
    return db


def exchange(db, env):
    method, route = env["REQUEST_METHOD"], env["PATH_INFO"]
    if method == "GET" and route == "/":
        return "200 OK", "Оставьте добрые слова для следующего читателя."
    if method == "POST" and route == "/notes":
        size = env.get("CONTENT_LENGTH", "")
        if not re.fullmatch("[0-9]{1,3}", size) or int(size) > 80:
            return "413 Content Too Large", "Слишком длинное сообщение."
        raw = env["wsgi.input"].read(int(size)).decode("ascii", "replace")
        code = parse_qs(raw).get("code", [""])[0].strip()
        if not valid(code):
            return "400 Bad Request", "Проверьте код записки."
        # Repeated submissions never reset a moderator's decision.
        with db:
            db.execute("INSERT OR IGNORE INTO notes(code,book) VALUES(?,?)",
                       (code, int(code[4:7]) + 1))
        return "202 Accepted", "Код принят. Видны только одобренные записки."
    if method == "GET" and route == "/random":
        book = parse_qs(env["QUERY_STRING"]).get("book", [""])[0]
        if not re.fullmatch("[0-9]{1,3}", book) or not 1 <= int(book) <= 350:
            return "400 Bad Request", "Укажите номер тома от 1 до 350."
        row = db.execute("""SELECT code FROM notes WHERE book=? AND state=1
                            ORDER BY random() LIMIT 1""", (int(book),)).fetchone()
        if row and valid(row[0]):
            return "200 OK", f"Том {int(book)} · <code>{row[0]}</code>"
        return "200 OK", "В этой книге пока нет записок."
    return "404 Not Found", "Страница не найдена."


def application(path):
    def handle(env, respond):
        with closing(connect(path)) as db:
            status, message = exchange(db, env)
        body = PAGE.replace("{status}", message).encode("utf-8")
        respond(status, [("Content-Type", "text/html; charset=utf-8"),
                         ("Content-Length", str(len(body))), ("Cache-Control", "no-store"),
                         ("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'")])
        return [body]
    return handle


class QuietHandler(WSGIRequestHandler):
    def log_message(self, format, *args):
        pass


def moderate(db, code, approve):
    if not valid(code):
        return False
    with db:
        return bool(db.execute("UPDATE notes SET state=? WHERE code=?",
                               (1 if approve else -1, code)).rowcount)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("db")
    parser.add_argument("action", choices=["serve", "pending", "approve", "reject"])
    parser.add_argument("code", nargs="?")
    args = parser.parse_args()
    if args.action == "serve":
        with make_server("127.0.0.1", 8765, application(args.db),
                         handler_class=QuietHandler) as server:
            server.serve_forever()
    else:
        with closing(connect(args.db)) as db:
            if args.action == "pending":
                for book, code in db.execute("SELECT book,code FROM notes WHERE state=0"):
                    print(book, code)
            elif not moderate(db, args.code or "", args.action == "approve"):
                parser.error("Unknown code")
