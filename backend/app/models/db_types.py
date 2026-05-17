from sqlalchemy.dialects.mysql import CHAR


def uuid_char():
    return CHAR(36, collation="utf8mb4_bin")
