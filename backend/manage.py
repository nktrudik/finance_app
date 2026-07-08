"""Small operational CLI for local Finly development."""

import argparse
from collections.abc import Callable

from sqlalchemy.orm import sessionmaker

from app.config import config
from app.core.database import Base, engine
from app.core.models import User
from app.core.qdrant_client import get_qdrant_client
from app.core.security import hash_password
from app.services.indexing_service import IndexingService


def check_qdrant() -> None:
    """Print indexed transaction counts for all local users."""
    session_factory = sessionmaker(bind=engine)
    db = session_factory()
    try:
        users = db.query(User).all()
        if not users:
            print("No users found.")
            return

        client = get_qdrant_client(config.QDRANT_URL)
        indexing_service = IndexingService(client)
        total_transactions = 0

        print("\nQdrant transaction statistics\n")
        print("=" * 60)
        for user in users:
            count = indexing_service.count_user_transactions(user.id)
            total_transactions += count
            print(f"User ID: {user.id}")
            print(f"Email: {user.email}")
            print(f"Transactions in Qdrant: {count}")
            print("-" * 60)
        print(f"\nTotal transactions: {total_transactions}\n")
    finally:
        db.close()


def check_db() -> None:
    """Print local database users."""
    session_factory = sessionmaker(bind=engine)
    db = session_factory()
    try:
        users = db.query(User).all()
        print(f"Users in database: {len(users)}\n")
        print("=" * 60)
        for user in users:
            print(f"ID: {user.id}")
            print(f"Email: {user.email}")
            print(f"Username: {user.username}")
            print(f"Created at: {user.created_at}")
            print("-" * 60)
    finally:
        db.close()


def reset_db() -> None:
    """Drop and recreate local database tables after explicit confirmation."""
    confirm = input("This will delete all local database records. Continue? (yes/no): ")
    if confirm.lower() != "yes":
        print("Canceled.")
        return
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    print("Database reset complete.")


def seed_db() -> None:
    """Create local demo users when they do not already exist."""
    session_factory = sessionmaker(bind=engine)
    db = session_factory()
    demo_users = [
        {"email": "alex@example.com", "username": "alex", "password": "password123"},  # nosec B105
        {"email": "sam@example.com", "username": "sam", "password": "password123"},  # nosec B105
    ]

    try:
        for user_data in demo_users:
            existing = db.query(User).filter(User.email == user_data["email"]).first()
            if existing:
                print(f"User already exists: {user_data['username']}")
                continue
            db.add(
                User(
                    email=user_data["email"],
                    username=user_data["username"],
                    hashed_password=hash_password(user_data["password"]),
                )
            )
            print(f"Created user: {user_data['username']}")
        db.commit()
    finally:
        db.close()


def delete_user(user_id: int) -> None:
    """Delete one local user and that user's indexed Qdrant transactions."""
    session_factory = sessionmaker(bind=engine)
    db = session_factory()
    try:
        user = db.query(User).filter(User.id == user_id).first()
        if user is None:
            print(f"User with ID={user_id} was not found.")
            return

        confirm = input(f"Delete user {user.username} and indexed transactions? (yes/no): ")
        if confirm.lower() != "yes":
            print("Canceled.")
            return

        client = get_qdrant_client(config.QDRANT_URL)
        indexing_service = IndexingService(client)
        indexing_service.delete_user_transactions(user_id)
        db.delete(user)
        db.commit()
        print(f"Deleted user: {user.username}")
    finally:
        db.close()


def create_tables() -> None:
    """Create local database tables."""
    Base.metadata.create_all(bind=engine)
    print("Database tables are ready.")


def main() -> None:
    """Parse and execute CLI commands."""
    parser = argparse.ArgumentParser(description="Manage a local Finly backend.")
    parser.add_argument(
        "command",
        choices=["check-db", "check-qdrant", "reset-db", "seed-db", "create-tables", "delete-user"],
    )
    parser.add_argument("user_id", type=int, nargs="?")
    args = parser.parse_args()

    if args.command == "delete-user":
        if args.user_id is None:
            print("Usage: python manage.py delete-user <user_id>")
            return
        delete_user(args.user_id)
        return

    commands: dict[str, Callable[[], None]] = {
        "check-db": check_db,
        "check-qdrant": check_qdrant,
        "reset-db": reset_db,
        "seed-db": seed_db,
        "create-tables": create_tables,
    }
    commands[args.command]()


if __name__ == "__main__":
    main()
