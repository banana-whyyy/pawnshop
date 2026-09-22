from pathlib import Path
from decimal import Decimal

from fastapi import FastAPI, Request, HTTPException, Form
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates

from .database import get_connection


app = FastAPI(title="Ломбард")

BASE_DIR = Path(__file__).resolve().parent

app.mount(
    "/static",
    StaticFiles(directory=BASE_DIR / "static"),
    name="static",
)

templates = Jinja2Templates(
    directory=BASE_DIR / "templates"
)


@app.get("/", response_class=HTMLResponse)
async def get_items(
    request: Request,
    search: str = "",
    sort: str = "id",
    order: str = "asc",
):
    sort_columns = {
        "id": "pledged_items.id",
        "name": "pledged_items.name",
        "appraised_value": "pledged_items.appraised_value",
    }

    sort_column = sort_columns.get(
        sort,
        "pledged_items.id",
    )
    sort_order = "DESC" if order == "desc" else "ASC"

    query = """
        SELECT
            pledged_items.id,
            pledged_items.name,
            pledged_items.description,
            pledged_items.appraised_value,
            pledged_items.status,
            item_categories.name AS category_name
        FROM pledged_items
        JOIN item_categories
            ON item_categories.id = pledged_items.category_id
    """

    conditions = ["pledged_items.status <> 'sold'"]
    parameters = []

    if search:
        conditions.append("pledged_items.name ILIKE %s")
        parameters.append(f"%{search}%")

    query += " WHERE " + " AND ".join(conditions)

    query += f"""
        ORDER BY {sort_column} {sort_order}
        LIMIT 5;
    """

    async with await get_connection() as connection:
        cursor = await connection.execute(
            query,
            parameters,
        )
        items = await cursor.fetchall()

    return templates.TemplateResponse(
        request=request,
        name="items.html",
        context={
            "items": items,
            "search": search,
            "sort": sort,
            "order": order,
        },
    )

@app.get("/items", response_class=HTMLResponse)
async def get_items(request: Request):
    async with await get_connection() as connection:
        cursor = await connection.execute(
            """
            SELECT
                pledged_items.id,
                pledged_items.name,
                pledged_items.description,
                pledged_items.appraised_value,
                pledged_items.status,
                item_categories.name AS category_name
            FROM pledged_items
            JOIN item_categories
                ON item_categories.id = pledged_items.category_id
            WHERE pledged_items.status <> 'sold'
            ORDER BY pledged_items.id
            LIMIT 5;
            """
        )
        items = await cursor.fetchall()

    return templates.TemplateResponse(
        request=request,
        name="items.html",
        context={"items": items},
    )


@app.get(
    "/items/{item_id}",
    response_class=HTMLResponse,
)
async def item_detail(
    request: Request,
    item_id: int,
):
    async with await get_connection() as connection:
        cursor = await connection.execute(
            """
            SELECT
                pledged_items.id,
                pledged_items.name,
                pledged_items.description,
                pledged_items.appraised_value,
                pledged_items.status,
                item_categories.name AS category_name
            FROM pledged_items
            JOIN item_categories
                ON item_categories.id = pledged_items.category_id
            WHERE pledged_items.id = %s
                AND pledged_items.status <> 'sold';
            """,
            (item_id,),
        )
        item = await cursor.fetchone()

    if item is None:
        raise HTTPException(
            status_code=404,
            detail="Предмет не найден",
        )

    return templates.TemplateResponse(
        request=request,
        name="item_detail.html",
        context={"item": item},
    )

@app.get(
    "/items/{item_id}/edit",
    response_class=HTMLResponse,
)
async def edit_item_page(
    request: Request,
    item_id: int,
):
    async with await get_connection() as connection:
        item_cursor = await connection.execute(
            """
            SELECT
                id,
                name,
                description,
                appraised_value,
                category_id
            FROM pledged_items
            WHERE id = %s;
            """,
            (item_id,),
        )
        item = await item_cursor.fetchone()

        if item is None:
            raise HTTPException(
                status_code=404,
                detail="Предмет не найден",
            )

        categories_cursor = await connection.execute(
            """
            SELECT id, name
            FROM item_categories
            ORDER BY name;
            """
        )
        categories = await categories_cursor.fetchall()

    return templates.TemplateResponse(
        request=request,
        name="edit_item.html",
        context={
            "item": item,
            "categories": categories,
        },
    )


@app.post("/items/{item_id}/edit")
async def update_item(
    item_id: int,
    name: str = Form(...),
    description: str = Form(""),
    appraised_value: Decimal = Form(...),
    category_id: int = Form(...),
):
    async with await get_connection() as connection:
        cursor = await connection.execute(
            """
            UPDATE pledged_items
            SET
                name = %s,
                description = %s,
                appraised_value = %s,
                category_id = %s,
                version = version + 1
            WHERE id = %s
            RETURNING id;
            """,
            (
                name.strip(),
                description.strip() or None,
                appraised_value,
                category_id,
                item_id,
            ),
        )
        updated_item = await cursor.fetchone()

        if updated_item is None:
            raise HTTPException(
                status_code=404,
                detail="Предмет не найден",
            )

    return RedirectResponse(
        url="/",
        status_code=303,
    )
