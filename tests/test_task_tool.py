import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from task_tool import TOOLS, TaskNotFoundError, TaskStore, dispatch


class TaskStoreTests(unittest.TestCase):
    def setUp(self):
        fd, self.path = tempfile.mkstemp(suffix=".json")
        os.close(fd)
        os.remove(self.path)
        self.store = TaskStore(self.path)

    def tearDown(self):
        if os.path.exists(self.path):
            os.remove(self.path)
        tmp_path = f"{self.path}.tmp"
        if os.path.exists(tmp_path):
            os.remove(tmp_path)

    def test_create_and_get_task(self):
        created = self.store.create_task("write tests")
        self.assertEqual(created["content"], "write tests")
        self.assertEqual(created["status"], "pending")

        fetched = self.store.get_task(created["id"])
        self.assertEqual(fetched, created)

    def test_create_task_rejects_empty_content(self):
        with self.assertRaises(ValueError):
            self.store.create_task("   ")

    def test_get_task_missing_raises(self):
        with self.assertRaises(TaskNotFoundError):
            self.store.get_task("does-not-exist")

    def test_list_tasks_filters_by_status(self):
        t1 = self.store.create_task("a")
        t2 = self.store.create_task("b")
        self.store.update_task(t2["id"], status="completed")

        all_tasks = self.store.list_tasks()
        self.assertEqual(len(all_tasks), 2)

        pending = self.store.list_tasks(status="pending")
        self.assertEqual([t["id"] for t in pending], [t1["id"]])

        completed = self.store.list_tasks(status="completed")
        self.assertEqual([t["id"] for t in completed], [t2["id"]])

    def test_list_tasks_rejects_invalid_status(self):
        with self.assertRaises(ValueError):
            self.store.list_tasks(status="bogus")

    def test_update_task_content_and_status(self):
        created = self.store.create_task("draft")
        updated = self.store.update_task(
            created["id"], content="final", status="in_progress"
        )
        self.assertEqual(updated["content"], "final")
        self.assertEqual(updated["status"], "in_progress")
        self.assertNotEqual(updated["updated_at"], created["updated_at"])

    def test_update_task_missing_raises(self):
        with self.assertRaises(TaskNotFoundError):
            self.store.update_task("does-not-exist", content="x")

    def test_delete_task(self):
        created = self.store.create_task("temp")
        self.assertTrue(self.store.delete_task(created["id"]))
        with self.assertRaises(TaskNotFoundError):
            self.store.get_task(created["id"])

    def test_delete_task_missing_raises(self):
        with self.assertRaises(TaskNotFoundError):
            self.store.delete_task("does-not-exist")

    def test_persists_across_store_instances(self):
        created = self.store.create_task("persisted")
        reopened = TaskStore(self.path)
        self.assertEqual(reopened.get_task(created["id"]), created)


class DispatchTests(unittest.TestCase):
    def setUp(self):
        fd, self.path = tempfile.mkstemp(suffix=".json")
        os.close(fd)
        os.remove(self.path)
        self.store = TaskStore(self.path)

    def tearDown(self):
        if os.path.exists(self.path):
            os.remove(self.path)
        tmp_path = f"{self.path}.tmp"
        if os.path.exists(tmp_path):
            os.remove(tmp_path)

    def test_dispatch_create_and_list(self):
        dispatch(self.store, "create_task", {"content": "via dispatch"})
        tasks = dispatch(self.store, "list_tasks", {})
        self.assertEqual(len(tasks), 1)
        self.assertEqual(tasks[0]["content"], "via dispatch")

    def test_dispatch_unknown_tool_raises(self):
        with self.assertRaises(ValueError):
            dispatch(self.store, "not_a_tool", {})

    def test_tool_schemas_cover_all_dispatchable_names(self):
        tool_names = {tool["name"] for tool in TOOLS}
        self.assertEqual(
            tool_names,
            {"create_task", "get_task", "list_tasks", "update_task", "delete_task"},
        )


if __name__ == "__main__":
    unittest.main()
