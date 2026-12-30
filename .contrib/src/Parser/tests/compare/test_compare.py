"""Exercise the Windows output checks with small, intentionally different databases."""

from pathlib import Path
import tempfile
import unittest

from compare import compare_files


class OutputChecks(unittest.TestCase):
    """Use real Lua 5.1 evaluation for categories, with empty shared fixtures."""

    def setUp(self):
        """Make the smallest flavor tree the category loader can use on each side."""
        root = tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.a, self.b = Path(root.name) / "a", Path(root.name) / "b"
        for db in (self.a, self.b):
            (db / "Standard/Categories").mkdir(parents=True)
            for name in ("NameDB.lua", "LocalizationDB.lua", "ReferenceDB.lua"):
                (db / "Standard" / name).touch()

    def category(self, left, right, right_setup=""):
        """Compare cache registrations with different generated data expressions."""
        name = "Standard/Categories/Example.lua"
        for db, expr, setup in ((self.a, left, ""), (self.b, right, right_setup)):
            (db / name).write_text(
                'local _, app = ...\napp.AddEventHandler("OnBuildDataCache", function(c)\n'
                'local ref = { 42 }\n' + setup + 'c[1] = ' + expr + '\nend)\n', encoding="utf-8")
        return compare_files(self.a, self.b, [name])

    def test_equivalent_data(self):
        """Accept dictionary key order and numerically equal Lua literals."""
        self.assertEqual(self.category("{a=1,b=2}", "{ b=2, a=1.0 }"), [])

    def test_changed_data(self):
        """Reject reordered children, lost aliases, changed IDs and different constructors."""
        for a, b, reason in (
            ("{1,2}", "{2,1}", "differs"),
            ("{ref,ref}", "{{42},{42}}", "shared reference"),
            ("app.CreateItem(1)", "app.CreateItem(2)", "differs"),
            ("app.CreateItem(1)", "app.CreateQuest(1)", "differs"),
        ):
            with self.subTest(a=a, b=b):
                self.assertIn(reason, " ".join(self.category(a, b)))

    def test_callbacks(self):
        """Accept shifted lines, but reject a different function body or captured value."""
        callback = "function() return ref[1] end"
        moved = "-- generated comment\n"
        self.assertEqual(self.category(callback, callback, moved), [])
        changed = self.category(callback, callback.replace("[1]", "[2]"), moved)
        self.assertIn("changed a function", " ".join(changed))
        self.assertIn("differs", " ".join(self.category(callback, callback, "ref[1] = 41\n")))

    def test_xml_and_paths(self):
        """Accept XML indentation, but reject changed load order or a missing file."""
        name = "Standard/Database.xml"
        (self.a / name).write_text("<db><a/><b/></db>", encoding="utf-8")
        self.assertTrue(compare_files(self.a, self.b, [name]))
        (self.b / name).write_text("<db>\n<a/>\n<b/>\n</db>", encoding="utf-8")
        self.assertEqual(compare_files(self.a, self.b, [name]), [])
        (self.b / name).write_text("<db><b/><a/></db>", encoding="utf-8")
        self.assertTrue(compare_files(self.a, self.b, [name]))
