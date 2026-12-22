#!/usr/bin/env python3
"""
Populates the EMPTY `person` table with fake test records.

- Uses the database settings of the service (config.ini, or environment variables if USE_ENV_CONFIG=true).
- personId of each record = date of birth as YYYYMMDD (8 digits) + 5 random digits, unique.
- Every generated record is validated with the same model as the service uses for POST /person
  (models.person.PersonCreate), so test data always matches the service rules.
- Does nothing if the table already contains records.

Usage (from the project directory, with the virtual environment activated):
    python populate_fake_data.py                 # 1000 records
    python populate_fake_data.py --count 200 --seed 42
"""
import argparse
import os
import random
import sys
from datetime import date, timedelta

# Make the project modules importable regardless of the current directory
PROJECT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, PROJECT_DIR)
os.chdir(PROJECT_DIR)

from sqlalchemy import create_engine, func, insert, select  # noqa: E402

from models.person import PersonCreate, person_table  # noqa: E402
from utils import definitions  # noqa: E402
from utils.config_utils import get_database_url, load_config  # noqa: E402

MALE_NAMES = [
    "James", "John", "Robert", "Michael", "William", "David", "Richard", "Joseph", "Thomas", "Charles",
    "Christopher", "Daniel", "Matthew", "Anthony", "Mark", "Donald", "Steven", "Paul", "Andrew", "Joshua",
    "Kenneth", "Kevin", "Brian", "George", "Timothy", "Ronald", "Edward", "Jason", "Jeffrey", "Ryan",
    "Jacob", "Gary", "Nicholas", "Eric", "Jonathan", "Stephen", "Larry", "Justin", "Scott", "Brandon",
    "Benjamin", "Samuel", "Gregory", "Alexander", "Patrick", "Frank", "Raymond", "Jack", "Dennis", "Jerry",
    "Tyler", "Aaron", "Henry", "Adam", "Peter", "Nathan", "Oliver", "Harry", "Oscar", "Leo",
]
FEMALE_NAMES = [
    "Mary", "Patricia", "Jennifer", "Linda", "Elizabeth", "Barbara", "Susan", "Jessica", "Sarah", "Karen",
    "Lisa", "Nancy", "Betty", "Margaret", "Sandra", "Ashley", "Kimberly", "Emily", "Donna", "Michelle",
    "Carol", "Amanda", "Dorothy", "Melissa", "Deborah", "Stephanie", "Rebecca", "Sharon", "Laura", "Cynthia",
    "Kathleen", "Amy", "Angela", "Shirley", "Anna", "Brenda", "Pamela", "Emma", "Nicole", "Helen",
    "Samantha", "Katherine", "Christine", "Debra", "Rachel", "Carolyn", "Janet", "Catherine", "Maria", "Heather",
    "Diane", "Ruth", "Julie", "Olivia", "Joyce", "Victoria", "Grace", "Sophia", "Charlotte", "Amelia",
]
SURNAMES = [
    "Smith", "Johnson", "Williams", "Brown", "Jones", "Miller", "Davis", "Wilson", "Anderson", "Taylor",
    "Thomas", "Moore", "Jackson", "Martin", "Lee", "Thompson", "White", "Harris", "Clark", "Lewis",
    "Robinson", "Walker", "Young", "Allen", "King", "Wright", "Scott", "Green", "Baker", "Adams",
    "Nelson", "Hill", "Campbell", "Mitchell", "Roberts", "Carter", "Phillips", "Evans", "Turner", "Parker",
    "Collins", "Edwards", "Stewart", "Morris", "Murphy", "Cook", "Rogers", "Morgan", "Cooper", "Peterson",
    "Bailey", "Reed", "Kelly", "Howard", "Cox", "Ward", "Richardson", "Watson", "Brooks", "Wood",
    "James", "Bennett", "Gray", "Hughes", "Price", "Sanders", "Myers", "Long", "Ross", "Foster",
    "Fisher", "Ellis", "Harrison", "Gibson", "Marshall", "Owens", "Graham", "Wallace", "Hamilton", "Cole",
    # Apostrophes are allowed by the service name validation
    "O'Brien", "O'Connor", "O'Neill", "D'Arcy",
]

BIRTH_DATE_FROM = date(1940, 1, 1)
BIRTH_DATE_TO = date(2008, 12, 31)
PATRONYM_SHARE = 0.8  # share of records with a patronym (the field is optional)
INSERT_BATCH_SIZE = 200
PERSON_ID_DATE_FORMAT = "%Y%m%d"  # first 8 digits of personId
PERSON_ID_RANDOM_DIGITS = definitions.person_id_len - 8  # remaining 5 random digits


def generate_person(rng: random.Random, used_ids: set) -> dict:
    gender = rng.choice(["male", "female"])
    name = rng.choice(MALE_NAMES if gender == "male" else FEMALE_NAMES)

    date_of_birth = BIRTH_DATE_FROM + timedelta(days=rng.randint(0, (BIRTH_DATE_TO - BIRTH_DATE_FROM).days))

    # personId: date of birth (YYYYMMDD) + 5 random digits, unique within the generated set.
    # Several persons may share a birth date, so on a collision only the 5 random digits are regenerated.
    date_part = date_of_birth.strftime(PERSON_ID_DATE_FORMAT)
    while True:
        random_part = "".join(rng.choice("0123456789") for _ in range(PERSON_ID_RANDOM_DIGITS))
        person_id = date_part + random_part
        if person_id not in used_ids:
            used_ids.add(person_id)
            break

    person = {
        "name": name,
        "surname": rng.choice(SURNAMES),
        "dateOfBirth": date_of_birth,
        "gender": gender,
        "personId": person_id,
    }
    # patronym is optional: it is omitted (not sent as null) when absent, as a client would do
    if rng.random() < PATRONYM_SHARE:
        person["patronym"] = rng.choice(MALE_NAMES)

    # Validate with the same model the service uses for POST /person
    return PersonCreate(**person).model_dump()


def main() -> int:
    parser = argparse.ArgumentParser(description="Populate the empty person table with fake test records.")
    parser.add_argument("--count", type=int, default=1000, help="number of records to create (default: 1000)")
    parser.add_argument("--seed", type=int, default=None, help="random seed for reproducible data")
    parser.add_argument("--config", default="config.ini", help="service configuration file (default: config.ini)")
    parser.add_argument("--db-url", default=None,
                        help="SQLAlchemy database URL (default: built from the service configuration)")
    args = parser.parse_args()

    if args.count < 1:
        print("ERROR: --count must be a positive number")
        return 1

    if args.db_url:
        db_url = args.db_url
    else:
        # The service uses "mysql://..." with the async 'databases' library; here the synchronous PyMySQL driver is used
        db_url = get_database_url(load_config(args.config)).replace("mysql://", "mysql+pymysql://", 1)

    engine = create_engine(db_url)
    with engine.begin() as connection:
        existing = connection.execute(select(func.count()).select_from(person_table)).scalar_one()
        if existing:
            print(f"The person table already contains {existing} records, nothing was added.")
            return 0

        rng = random.Random(args.seed)
        used_ids = set()
        records = [generate_person(rng, used_ids) for _ in range(args.count)]

        for start in range(0, len(records), INSERT_BATCH_SIZE):
            connection.execute(insert(person_table), records[start:start + INSERT_BATCH_SIZE])

    print(f"{len(records)} fake records were added to the person table.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
