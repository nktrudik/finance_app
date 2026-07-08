.PHONY: install run-backend run-frontend docker-up test lint format security

install:
	python -m pip install -r backend/requirements.txt
	cd frontend && npm install

run-backend:
	cd backend && uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

run-frontend:
	cd frontend && npm run dev

docker-up:
	docker compose up --build

test:
	pytest

lint:
	ruff check .
	mypy .

format:
	ruff check --fix .
	ruff format .

security:
	bandit -r backend/app
