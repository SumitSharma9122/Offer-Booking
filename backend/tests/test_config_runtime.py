from app.core.config import Settings, _as_list, get_settings, validate_runtime_settings


def test_as_list_parses_json_style_lists():
    assert _as_list(
        '["https://app.example.com","https://admin.example.com"]',
        [],
    ) == [
        "https://app.example.com",
        "https://admin.example.com",
    ]


def test_get_settings_parses_env_lists(monkeypatch):
    monkeypatch.setenv(
        "ALLOWED_ORIGINS",
        '["https://app.example.com","https://admin.example.com"]',
    )
    monkeypatch.setenv(
        "ALLOWED_HOSTS",
        '["api.example.com","admin.example.com"]',
    )

    get_settings.cache_clear()
    settings = get_settings()

    assert settings.allowed_origins == [
        "https://app.example.com",
        "https://admin.example.com",
    ]
    assert settings.allowed_hosts == [
        "api.example.com",
        "admin.example.com",
    ]

    get_settings.cache_clear()


def test_validate_runtime_settings_rejects_placeholder_secret():
    settings = Settings(
        app_env="production",
        debug=False,
        secret_key="dev-secret-key-change-this",
        allowed_hosts=["api.example.com"],
    )

    try:
        validate_runtime_settings(settings)
        raise AssertionError("Expected production secret validation to fail")
    except ValueError as error:
        assert "SECRET_KEY" in str(error)


def test_validate_runtime_settings_rejects_wildcard_hosts():
    settings = Settings(
        app_env="production",
        debug=False,
        secret_key="x" * 32,
        allowed_hosts=["*"],
    )

    try:
        validate_runtime_settings(settings)
        raise AssertionError("Expected wildcard host validation to fail")
    except ValueError as error:
        assert "ALLOWED_HOSTS" in str(error)


def test_validate_runtime_settings_allows_secure_production_settings():
    settings = Settings(
        app_env="production",
        debug=False,
        secret_key="x" * 32,
        allowed_hosts=["api.example.com"],
        allowed_origins=["https://app.example.com"],
    )

    validate_runtime_settings(settings)
