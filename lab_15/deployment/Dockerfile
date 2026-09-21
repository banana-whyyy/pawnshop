FROM python:3.13-slim

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY lab_15 ./lab_15

CMD ["uvicorn", "lab_15.app:app", "--host", "0.0.0.0", "--port", "8000"]
