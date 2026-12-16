# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Logging for the application. Never log passwords, PINs, tokens or phone numbers."""
#~ import logging
#~ 
#~ 
#~ # Sends the "app.*" loggers to the console with time, level and source.
#~ # The handler check stops duplicate lines if this is called more than once.
#~ def configure_logging(level: str) -> None:
#~     logger = logging.getLogger("app")
#~     logger.setLevel(level)
#~     if not logger.handlers:
#~         handler = logging.StreamHandler()
#~         handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(name)s: %(message)s"))
#~         logger.addHandler(handler)
