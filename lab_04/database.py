import os
from collections.abc import AsyncIterator

from dotenv import load_dotenv
from psycopg import AsyncConnection


load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL не задана")


async def get_connection() -> AsyncIterator[AsyncConnection]:
    async with await AsyncConnection.connect(DATABASE_URL) as connection:
        yield connection