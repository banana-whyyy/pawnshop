from pathlib import Path
from decimal import Decimal
from datetime import date

from fastapi import Depends, FastAPI, Request, HTTPException, Form
from fastapi.responses import RedirectResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from psycopg import AsyncConnection
from psycopg.rows import dict_row

from lab_04.database import get_connection


BASE_DIR = Path(__file__).resolve().parent

app = FastAPI(title="Ломбард")

app.mount(
    "/static",
    StaticFiles(directory=BASE_DIR / "static"),
    name="static",
)

templates = Jinja2Templates(directory=BASE_DIR / "templates")


@app.get("/")
async def root() -> RedirectResponse:
    return RedirectResponse(url="/items")


@app.get("/items")
async def items_list(
    request: Request,
    connection: AsyncConnection = Depends(get_connection),
):
    async with connection.cursor(row_factory=dict_row) as cursor:
        await cursor.execute(
            """
            SELECT
                pledged_items.id,
                pledged_items.name,
                item_categories.name category_name,
                pledged_items.appraised_value,
                pledged_items.status
            FROM pledged_items
            JOIN item_categories
                ON pledged_items.category_id = item_categories.id
            ORDER BY pledged_items.id
            """
        )
        items = await cursor.fetchall()

    return templates.TemplateResponse(
        request=request,
        name="items.html",
        context={"items": items},
    )


@app.get("/items/new")
async def item_create_form(
    request: Request,
    connection: AsyncConnection = Depends(get_connection),
):
    async with connection.cursor(row_factory=dict_row) as cursor:
        await cursor.execute(
            """
            SELECT id, name
            FROM item_categories
            ORDER BY name
            """
        )
        categories = await cursor.fetchall()

    return templates.TemplateResponse(
        request=request,
        name="item_form.html",
        context={
            "categories": categories,
            "item": None,
            "form_title": "Добавление залогового предмета",
            "submit_text": "Добавить предмет",
            "form_action": "/items/new",
        },
    )


@app.post("/items/new")
async def item_create(
    name: str = Form(...),
    description: str = Form(""),
    category_id: int = Form(...),
    appraised_value: Decimal = Form(...),
    status: str = Form(...),
    connection: AsyncConnection = Depends(get_connection),
) -> RedirectResponse:
    async with connection.cursor() as cursor:
        await cursor.execute(
            """
            INSERT INTO pledged_items (
                category_id,
                name,
                description,
                appraised_value,
                status
            )
            VALUES (%s, %s, %s, %s, %s)
            """,
            (
                category_id,
                name,
                description or None,
                appraised_value,
                status,
            ),
        )

    return RedirectResponse(url="/items", status_code=303)


@app.get("/items/{item_id}/edit")
async def item_edit_form(
    item_id: int,
    request: Request,
    connection: AsyncConnection = Depends(get_connection),
):
    async with connection.cursor(row_factory=dict_row) as cursor:
        await cursor.execute(
            """
            SELECT
                id,
                category_id,
                name,
                description,
                appraised_value,
                status
            FROM pledged_items
            WHERE id = %s
            """,
            (item_id,),
        )
        item = await cursor.fetchone()

        if item is None:
            raise HTTPException(
                status_code=404,
                detail="Залоговый предмет не найден",
            )

        await cursor.execute(
            """
            SELECT id, name
            FROM item_categories
            ORDER BY name
            """
        )
        categories = await cursor.fetchall()

    return templates.TemplateResponse(
        request=request,
        name="item_form.html",
        context={
            "categories": categories,
            "item": item,
            "form_title": "Редактирование залогового предмета",
            "submit_text": "Сохранить изменения",
            "form_action": f"/items/{item_id}/edit",
        },
    )


@app.post("/items/{item_id}/edit")
async def item_edit(
    item_id: int,
    name: str = Form(...),
    description: str = Form(""),
    category_id: int = Form(...),
    appraised_value: Decimal = Form(...),
    status: str = Form(...),
    connection: AsyncConnection = Depends(get_connection),
) -> RedirectResponse:
    async with connection.cursor() as cursor:
        await cursor.execute(
            """
            UPDATE pledged_items
            SET
                category_id = %s,
                name = %s,
                description = %s,
                appraised_value = %s,
                status = %s
            WHERE id = %s
            """,
            (
                category_id,
                name,
                description or None,
                appraised_value,
                status,
                item_id,
            ),
        )

        if cursor.rowcount == 0:
            raise HTTPException(
                status_code=404,
                detail="Залоговый предмет не найден",
            )

    return RedirectResponse(url="/items", status_code=303)


@app.get("/report")
async def items_report(
    request: Request,
    connection: AsyncConnection = Depends(get_connection),
):
    async with connection.cursor(row_factory=dict_row) as cursor:
        await cursor.execute(
            """
            SELECT
                pledged_items.id,
                pledged_items.name,
                item_categories.name category_name,
                pledged_items.appraised_value,
                pledged_items.status
            FROM pledged_items
            JOIN item_categories
                ON pledged_items.category_id = item_categories.id
            ORDER BY item_categories.name, pledged_items.name
            """
        )
        items = await cursor.fetchall()

        await cursor.execute(
            """
            SELECT
                COUNT(*) items_count,
                SUM(appraised_value) total_value,
                ROUND(AVG(appraised_value), 2) average_value
            FROM pledged_items
            """
        )
        statistics = await cursor.fetchone()

    status_labels = {
        "stored": "На хранении",
        "redeemed": "Выкуплен",
        "sold": "Продан",
        "forfeited": "Не выкуплен",
    }

    return templates.TemplateResponse(
        request=request,
        name="report.html",
        context={
            "items": items,
            "statistics": statistics,
            "status_labels": status_labels,
            "report_date": date.today().strftime("%d.%m.%Y"),
        },
    )