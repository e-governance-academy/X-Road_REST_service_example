# This file contains constants that are used multiple times throughout the code.

name_len = 128
surname_len = 128
patronym_len = 128
person_id_len = 13
# PersonID format: exactly 13 ASCII digits
person_id_pattern = r'^[0-9]{13}$'
# Separators allowed between parts of a compound name: a single space or a single hyphen-minus (U+002D)
name_separator_pattern = r'[ -]'