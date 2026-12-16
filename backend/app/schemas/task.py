from pydantic import BaseModel


# Who should pack a line; null removes the worker.
class WorkerAssignment(BaseModel):
    worker_id: int | None
