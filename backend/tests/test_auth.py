from fastapi.testclient import TestClient


def test_register_and_login_happy_path(client: TestClient) -> None:
    register_response = client.post(
        "/api/v1/auth/register",
        json={
            "email": "alex@example.com",
            "username": "alex",
            "password": "password123",
        },
    )
    assert register_response.status_code == 201
    assert register_response.json()["email"] == "alex@example.com"

    login_response = client.post(
        "/api/v1/auth/login",
        data={"username": "alex", "password": "password123"},
    )
    assert login_response.status_code == 200
    payload = login_response.json()
    assert payload["token_type"] == "bearer"  # noqa: S105
    assert isinstance(payload["access_token"], str)
