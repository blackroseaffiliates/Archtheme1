import unittest

from system_monitor import app_loads, parse_process, process_role, stoppable_renderer


class MonitorTest(unittest.TestCase):
    def test_process_name_with_parentheses_keeps_linux_field_offsets(self):
        data = "43 (web content) (pool)) S 17 0 0 0 0 0 0 0 0 0 6 7 0 0 0 0 0 0 999 0 5"
        self.assertEqual(parse_process(data), (17, 13, 999, 5))

    def test_recognizes_rewritten_electron_title_and_protects_helpers(self):
        self.assertEqual(process_role("ChatGPT", b"/opt/ChatGPT --type=renderer --lang=en\x00"), ("Web renderer", True))
        self.assertEqual(process_role("ChatGPT", b"ChatGPT\x00--type=gpu-process\x00"), ("Graphics (GPU)", False))
        self.assertEqual(process_role("codex", b"codex\x00app-server"), ("Codex agent", False))
        self.assertFalse(stoppable_renderer(10, 1, {10: ("chatgpt", 10)}, {10: (1, 0, 1, 5)}, "chatgpt", True, True))
        self.assertFalse(stoppable_renderer(11, 2, {11: ("chatgpt", 10)}, {11: (10, 0, 1, 5)}, "chatgpt", True, True))
        self.assertFalse(stoppable_renderer(11, 1, {11: ("chatgpt", 10)}, {11: (10, 0, 1, 5)}, "chatgpt", True, False))
        self.assertTrue(stoppable_renderer(11, 1, {11: ("chatgpt", 10)}, {11: (10, 0, 1, 5)}, "chatgpt", True, True))

    def test_uses_whole_machine_cpu_capacity(self):
        old = {10: (1, 100, 3, 1), 11: (10, 10, 4, 1)}
        new = {10: (1, 260, 3, 1), 11: (10, 150, 4, 1)}
        rows = app_loads([["browser", 10]], old, new, 1, ticks_per_second=100,
                         page_bytes=4096, total_ticks=500, busy_ticks=300)
        self.assertEqual(rows[0]["cpu"], 60.0)
        rows = app_loads([["browser", 10]], old, new, 1, ticks_per_second=100,
                         page_bytes=4096, total_ticks=500, busy_ticks=250)
        self.assertEqual(rows[0]["cpu"], 50.0)

    def test_groups_unique_children_and_ignores_new_pid_sample(self):
        old = {10: (1, 100, 3, 1), 11: (10, 20, 4, 5), 20: (1, 40, 1, 1),
               21: (20, 1000, 1, 1)}
        new = {10: (1, 105, 3, 8), 11: (10, 25, 4, 12), 20: (1, 42, 1, 4),
               21: (20, 0, 2, 7), 99: (1, 8000, 5, 1000)}
        rows = app_loads([["browser", 10], ["browser", 11], ["browser", 10], ["writer", 20]],
                         old, new, 0.5, ticks_per_second=100, page_bytes=4096)
        self.assertEqual(rows, [{"key": "browser", "cpu": 20.0, "rss": 20 * 4096},
                                {"key": "writer", "cpu": 4.0, "rss": 11 * 4096}])


if __name__ == "__main__":
    unittest.main()
