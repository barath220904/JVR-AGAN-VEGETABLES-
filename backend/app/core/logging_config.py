# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Logging for the application. Never log passwords, PINs, tokens or phone numbers."""
#~ import logging
#~ 
#~ 
#~ def configure_logging(level: str) -> None:
#~     logger = logging.getLogger("app")
#~     logger.setLevel(level)
#~     if not logger.handlers:
#~         handler = logging.StreamHandler()
#~         handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(name)s: %(message)s"))
#~         logger.addHandler(handler)
