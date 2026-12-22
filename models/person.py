import enum
import sqlalchemy

from pydantic import BaseModel, Field, validator, ValidationError
from datetime import date, datetime
from typing import Optional, Union, Any
import re

from utils import definitions

metadata = sqlalchemy.MetaData()

class genderEnum(str, enum.Enum):
    male = "male"
    female = "female"

# Model for interacting with the database via ORM
person_table = sqlalchemy.Table(
    "person",
    metadata,
    sqlalchemy.Column("id", sqlalchemy.Integer, primary_key=True),
    sqlalchemy.Column("name", sqlalchemy.String(definitions.name_len), nullable=False),
    sqlalchemy.Column("surname", sqlalchemy.String(definitions.surname_len), nullable=False),
    sqlalchemy.Column("patronym", sqlalchemy.String(definitions.patronym_len)),
    sqlalchemy.Column("dateOfBirth", sqlalchemy.Date, nullable=False),
    sqlalchemy.Column("gender", sqlalchemy.Enum(genderEnum), nullable=False),
    sqlalchemy.Column("personId", sqlalchemy.String(definitions.person_id_len), unique=True, nullable=False, index=True),
)


# PersonID validation: the format (13 ASCII digits) is enforced by the Field pattern and published in openapi.json;
# this function repeats the format check explicitly in the code.
def check_person_id(value: str) -> str:
    if not re.fullmatch(definitions.person_id_pattern, value):
        raise ValueError(f'personId must consist of exactly {definitions.person_id_len} digits 0-9')
    return value


# Name validation (name, surname, patronym): letters of any alphabet and apostrophe; parts of a compound name may be
# separated by a single space or a single hyphen-minus (e.g. "Mary Jane", "Smith-Jones", "O'Brien").
# Leading/trailing and repeated separators are rejected.
def is_valid_name(value: str) -> bool:
    parts = re.split(definitions.name_separator_pattern, value)
    return all(part and all(char.isalpha() or char == "'" for char in part) for part in parts)

# Data model used for validating request data
class PersonMainModel(BaseModel):
    name: str = Field(min_length=1, max_length=definitions.name_len)
    surname: str = Field(min_length=1, max_length=definitions.surname_len)
    patronym: str = Field(None, max_length=definitions.patronym_len)
    dateOfBirth: date
    gender: str
    personId: str = Field(min_length=definitions.person_id_len, max_length=definitions.person_id_len,
                          pattern=definitions.person_id_pattern)

    @validator('dateOfBirth')
    def validate_date_of_birth(cls, value):
        if value and value > date.today():
            raise ValueError('dateOfBirth cannot be in the future')
        return value

    @validator('name', 'surname', 'patronym')
    def validate_name(cls, value):
        if value and not is_valid_name(value):
            raise ValueError("Names must contain only letters and apostrophe; parts may be separated "
                             "by a single space or hyphen (-)")
        return value

    @validator('gender')
    def validate_gender(cls, value):
        if value and value not in ['male', 'female']:
            raise ValueError('Gender must be either "male" or "female"')
        return value

    @validator('personId')
    def validate_person_id(cls, value):
        return check_person_id(value)


class PersonCreate(PersonMainModel):
    pass


class PersonUpdate(PersonMainModel):
    pass


class PersonDelete(BaseModel):
    personId: str = Field(min_length=definitions.person_id_len, max_length=definitions.person_id_len,
                          pattern=definitions.person_id_pattern)

    @validator('personId')
    def validate_person_id(cls, value):
        return check_person_id(value)


class PersonGet(PersonMainModel):
    name: Optional[str] = Field(None, min_length=1, max_length=definitions.name_len)
    surname: Optional[str] = Field(None, min_length=1, max_length=definitions.surname_len)
    patronym: Optional[str] = Field(None, max_length=definitions.patronym_len)
    dateOfBirth: Optional[date] = Field(None)
    gender: Optional[str] = Field(None, max_length=128)
    personId: Optional[str] = Field(None, min_length=definitions.person_id_len, max_length=definitions.person_id_len,
                                    pattern=definitions.person_id_pattern)