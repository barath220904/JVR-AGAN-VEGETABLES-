# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Manual JSON backups of every table."""
#~ import json
#~ import logging
#~ from datetime import date, datetime
#~ from pathlib import Path
#~ 
#~ from fastapi import HTTPException
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.core.config import get_settings
#~ from app.database.base import Base
#~ from app.models import BackupRecordModel
#~ from app.schemas.settings import BackupInput, backup_record_json
#~ from app.utils.helpers import iso_datetime, utc_now
#~ 
#~ logger = logging.getLogger(__name__)
#~ 
#~ 
#~ # Converts dates and times to text so the row can be written as JSON.
#~ def _json_value(value):
#~     if isinstance(value, datetime):
#~         return iso_datetime(value)
#~     if isinstance(value, date):
#~         return value.isoformat()
#~     return value
#~ 
#~ 
#~ # Every row of every table. This includes password hashes, so keep backup files private.
#~ def _snapshot(db: Session) -> dict:
#~     tables = {}
#~     for table in Base.metadata.sorted_tables:
#~         rows = db.execute(select(table)).mappings().all()
#~         tables[table.name] = [{key: _json_value(value) for key, value in row.items()} for row in rows]
#~     return {"created_at": utc_now().isoformat(), "tables": tables}
#~ 
#~ 
#~ # The five most recent backup attempts, newest first.
#~ def list_backups(db: Session) -> list[dict]:
#~     rows = db.scalars(select(BackupRecordModel).order_by(BackupRecordModel.at.desc(), BackupRecordModel.id.desc()).limit(5)).all()
#~     return [backup_record_json(row) for row in rows]
#~ 
#~ 
#~ # Writes a JSON backup file into BACKUP_DIR and records the result.
#~ # A failure is recorded in the history too, then reported as 500.
#~ def run_backup(db: Session, payload: BackupInput | None) -> dict:
#~     now = utc_now()
#~     filename = f"mandi-backup-{now.strftime('%Y%m%d-%H%M%S')}.json"
#~     note = payload.note.strip() if payload else "Manual backup"
#~     record = BackupRecordModel(at=now, note=note or "Manual backup", outcome="failed")
#~     db.add(record)
#~     db.flush()
#~     try:
#~         directory = Path(get_settings().backup_dir)
#~         directory.mkdir(parents=True, exist_ok=True)
#~         path = directory / filename
#~         path.write_text(json.dumps(_snapshot(db), ensure_ascii=False, indent=2, default=str), encoding="utf-8")
#~         record.outcome = "success"
#~         record.file_name = filename
#~         record.note = f"{record.note[:470]} · {path.stat().st_size} bytes"  # column holds 500
#~         db.commit()
#~         db.refresh(record)
#~         return backup_record_json(record)
#~     except Exception as exc:
#~         logger.exception("Backup failed")
#~         record.outcome = "failed"
#~         record.note = f"Backup failed: {type(exc).__name__}"
#~         db.commit()
#~         raise HTTPException(status_code=500, detail=record.note)
