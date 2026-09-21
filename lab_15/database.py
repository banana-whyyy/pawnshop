import os

from dotenv import load_dotenv
from psycopg import AsyncConnection
from psycopg.rows import dict_row


load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL не задана")


async def get_connection() -> AsyncConnection:
    return await AsyncConnection.connect(
        DATABASE_URL,
        row_factory=dict_row,
    )