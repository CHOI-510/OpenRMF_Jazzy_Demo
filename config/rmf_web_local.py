"""Loopback-only RMF Web API config; RMF_WEB_API_PORT is optional."""
import os

from api_server.default_config import config as default_config

port = int(os.environ.get('RMF_WEB_API_PORT', '18080'))
config = {**default_config, 'host': '127.0.0.1', 'port': port,
          'public_url': f'http://127.0.0.1:{port}'}
