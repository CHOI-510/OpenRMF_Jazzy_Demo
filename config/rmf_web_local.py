"""Loopback-only RMF Web API configuration for the Office demo."""
from api_server.default_config import config as default_config

config = {**default_config, 'host': '127.0.0.1', 'port': 18080,
          'public_url': 'http://127.0.0.1:18080'}
