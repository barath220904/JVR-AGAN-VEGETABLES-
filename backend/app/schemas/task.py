from pydantic import BaseModel


class WorkerAssignment(BaseModel):
    worker_id: int | None
