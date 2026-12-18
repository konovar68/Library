import io
import tempfile
import unittest
from contextlib import closing

import relay

CODE = "L70-000-00-2b014c"


class Exchange(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = directory.name + "/notes.sqlite"
        self.app = relay.application(self.path)

    def visit(self, post=None, book=1):
        content = b"" if post is None else ("code=" + post).encode()
        env = {"REQUEST_METHOD": "GET" if post is None else "POST",
               "PATH_INFO": "/random" if post is None else "/notes",
               "QUERY_STRING": f"book={book}", "CONTENT_LENGTH": str(len(content)),
               "wsgi.input": io.BytesIO(content)}
        statuses = []
        page = self.app(env, lambda status, headers: statuses.append(status))
        return int(statuses[0][:3]), b"".join(page).decode()

    def test_moderation(self):
        self.assertEqual(self.visit(CODE)[0], 202)
        self.assertNotIn(CODE, self.visit()[1])
        with closing(relay.connect(self.path)) as db:
            self.assertTrue(relay.moderate(db, CODE, True))
            self.assertIn(CODE, self.visit()[1])
            self.assertNotIn(CODE, self.visit(book=2)[1])
            self.assertTrue(relay.moderate(db, CODE, False))
            self.visit(CODE)
            self.assertNotIn(CODE, self.visit()[1])
            self.assertEqual(db.execute("SELECT state FROM notes").fetchall(), [(-1,)])

    def test_filter(self):
        for bad in ["S70.1234", CODE[:-1] + "0", "Привет", "", "L70-350-12-123456"]:
            self.assertEqual(self.visit(bad)[0], 400)
        self.assertEqual(self.visit("x" * 100)[0], 413)
        self.assertEqual(self.visit(book=351)[0], 400)
        for book in range(350):
            for a in range(6):
                for b in range(6):
                    prefix = f"L70-{book:03}-{a}{b}"
                    code = prefix + "-" + relay.hashlib.sha256(prefix.encode()).hexdigest()[:6]
                    self.assertTrue(relay.valid(code))


if __name__ == "__main__":
    unittest.main()
