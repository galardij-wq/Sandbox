"""A lightweight task-list tool for LLM function/tool calling.

Provides a JSON-file-backed task store plus JSON Schema tool definitions
(create_task, get_task, list_tasks, update_task, delete_task) and a
dispatch() function that routes a tool call's name/arguments to the
matching store method, so it can be wired into an OpenAI/Anthropic-style
function-calling loop.
"""

from __future__ import annotations

import json
import os
import threading
import uuid
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from typing import Any, Optional

VALID_STATUSES = ("pending", "in_progress", "completed")


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


@dataclass
class Task:
    id: str
    content: str
    status: str = "pending"
    created_at: str = field(default_factory=_now)
    updated_at: str = field(default_factory=_now)

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)


class TaskNotFoundError(KeyError):
    pass


class TaskStore:
    """JSON-file-backed storage for tasks, safe for single-process use."""

    def __init__(self, path: str = "tasks.json"):
        self.path = path
        self._lock = threading.Lock()
        if not os.path.exists(self.path):
            self._write({})

    def _read(self) -> dict[str, dict]:
        with open(self.path, "r", encoding="utf-8") as f:
            return json.load(f)

    def _write(self, data: dict[str, dict]) -> None:
        tmp_path = f"{self.path}.tmp"
        with open(tmp_path, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)
        os.replace(tmp_path, self.path)

    def create_task(self, content: str) -> dict[str, Any]:
        if not content or not content.strip():
            raise ValueError("content must be a non-empty string")
        task = Task(id=str(uuid.uuid4()), content=content)
        with self._lock:
            data = self._read()
            data[task.id] = task.to_dict()
            self._write(data)
        return task.to_dict()

    def get_task(self, task_id: str) -> dict[str, Any]:
        with self._lock:
            data = self._read()
        if task_id not in data:
            raise TaskNotFoundError(task_id)
        return data[task_id]

    def list_tasks(self, status: Optional[str] = None) -> list[dict[str, Any]]:
        if status is not None and status not in VALID_STATUSES:
            raise ValueError(f"status must be one of {VALID_STATUSES}")
        with self._lock:
            data = self._read()
        tasks = list(data.values())
        if status is not None:
            tasks = [t for t in tasks if t["status"] == status]
        return sorted(tasks, key=lambda t: t["created_at"])

    def update_task(
        self,
        task_id: str,
        content: Optional[str] = None,
        status: Optional[str] = None,
    ) -> dict[str, Any]:
        if status is not None and status not in VALID_STATUSES:
            raise ValueError(f"status must be one of {VALID_STATUSES}")
        with self._lock:
            data = self._read()
            if task_id not in data:
                raise TaskNotFoundError(task_id)
            if content is not None:
                data[task_id]["content"] = content
            if status is not None:
                data[task_id]["status"] = status
            data[task_id]["updated_at"] = _now()
            self._write(data)
            return data[task_id]

    def delete_task(self, task_id: str) -> bool:
        with self._lock:
            data = self._read()
            if task_id not in data:
                raise TaskNotFoundError(task_id)
            del data[task_id]
            self._write(data)
        return True


# ---------------------------------------------------------------------------
# Tool definitions (OpenAI/Anthropic-style JSON Schema function calling)
# ---------------------------------------------------------------------------

TOOLS: list[dict[str, Any]] = [
    {
        "name": "create_task",
        "description": "Create a new task and add it to the task list.",
        "parameters": {
            "type": "object",
            "properties": {
                "content": {
                    "type": "string",
                    "description": "Description of the task to create.",
                }
            },
            "required": ["content"],
        },
    },
    {
        "name": "get_task",
        "description": "Fetch a single task by id.",
        "parameters": {
            "type": "object",
            "properties": {
                "task_id": {"type": "string", "description": "The task's id."}
            },
            "required": ["task_id"],
        },
    },
    {
        "name": "list_tasks",
        "description": "List tasks, optionally filtered by status.",
        "parameters": {
            "type": "object",
            "properties": {
                "status": {
                    "type": "string",
                    "enum": list(VALID_STATUSES),
                    "description": "Only return tasks with this status.",
                }
            },
            "required": [],
        },
    },
    {
        "name": "update_task",
        "description": "Update a task's content and/or status.",
        "parameters": {
            "type": "object",
            "properties": {
                "task_id": {"type": "string", "description": "The task's id."},
                "content": {
                    "type": "string",
                    "description": "New description for the task.",
                },
                "status": {
                    "type": "string",
                    "enum": list(VALID_STATUSES),
                    "description": "New status for the task.",
                },
            },
            "required": ["task_id"],
        },
    },
    {
        "name": "delete_task",
        "description": "Delete a task by id.",
        "parameters": {
            "type": "object",
            "properties": {
                "task_id": {"type": "string", "description": "The task's id."}
            },
            "required": ["task_id"],
        },
    },
]


def dispatch(store: TaskStore, name: str, arguments: dict[str, Any]) -> Any:
    """Route a tool call's name/arguments to the matching TaskStore method."""
    handlers = {
        "create_task": store.create_task,
        "get_task": store.get_task,
        "list_tasks": store.list_tasks,
        "update_task": store.update_task,
        "delete_task": store.delete_task,
    }
    handler = handlers.get(name)
    if handler is None:
        raise ValueError(f"unknown tool: {name}")
    return handler(**arguments)
