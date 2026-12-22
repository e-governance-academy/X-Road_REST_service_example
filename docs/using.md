# Service Usage

### **Person Post**

Creates a single database record for a person.

| HTTP Method | Service Code | Base URL                                                               |
| ----------- | ------------ | ---------------------------------------------------------------------- |
| POST        | Person Post  | [http://your-server-ip:8000/person](http://your-server-ip:8000/person) |

#### Request Body:

```json
{
  "name": "Jane",
  "surname": "Doe",
  "patronym": "Jack",
  "dateOfBirth": "2024-10-11",
  "gender": "female",
  "personId": "1234567890123"
}
```

#### Parameter Description:

| Nesting Level | Parameter Name | Data Type              | Description                                                                                                 | Required |
| ------------- | -------------- | ---------------------- | ----------------------------------------------------------------------------------------------------------- | -------- |
| 1             | name           | String, min=1, max=128 | First name                                                                                                  | Yes      |
| 1             | surname        | String, min=1, max=128 | Last name                                                                                                   | Yes      |
| 1             | patronym       | String, min=0, max=128 | Middle name                                                                                                 | No       |
| 1             | dateOfBirth    | String                 | Date of birth                                                                                               | Yes      |
| 1             | gender         | String                 | Gender                                                                                                      | Yes      |
| 1             | personId       | String                 | Person identifier: exactly 13 digits 0-9, e.g. `1234567890123` | Yes      |

**Validation:** the service validates every field of the request (`422` on failure), independently of any validation in the client.
`personId` is checked for the format: exactly 13 digits 0-9 (also published as `pattern` in `openapi.json`).
`name`, `surname` and `patronym` may contain letters of any alphabet and apostrophe; parts of a compound name may be separated by a single space or hyphen (e.g. `Mary Jane`, `Smith-Jones`, `O'Brien`). Leading, trailing and repeated separators are rejected.

#### Example curl request:

```bash
curl -X 'POST' \
  'http://your-server-ip:8000/person' \
  -H 'accept: application/json' \
  -H 'Content-Type: application/json' \
  -d '{"name": "Марина", "surname": "Петренко", "patronym": "Петрівна", "dateOfBirth": "2024-10-11", "gender": "female", "personId": "2024101100001"}'
```

#### Success Response (HTTP Code 200):

```json
{
  "message": {
    "id": 2
  }
}
```

| Nesting Level | Parameter Name | Data Type | Description              | Required |
| ------------- | -------------- | --------- | ------------------------ | -------- |
| 1             | message        | Object    | Result data object       | Yes      |
| 2             | id             | Integer   | ID of the created record | Yes      |

#### Validation Error Response (HTTP Code 422):

```json
{
  "detail": [
    {
      "type": "string_pattern_mismatch",
      "loc": ["body", "personId"],
      "msg": "String should match pattern '^[0-9]{13}$'",
      "input": "12345678901ab",
      "ctx": {
        "error": {}
      }
    }
  ]
}
```

#### Bad Request Response (HTTP Code 400):

```json
{
  "detail": "Data integrity error"
}
```

---

### **Person Get All**

Returns all records from the database.

| HTTP Method | Service Code   | Base URL                                                               |
| ----------- | -------------- | ---------------------------------------------------------------------- |
| GET         | Person Get All | [http://your-server-ip:8000/person](http://your-server-ip:8000/person) |


#### Example curl request:

```bash
curl -X 'GET' \
  'http://your-server-ip:8000/person' \
  -H 'accept: application/json' \
  -H 'Content-Type: application/json'
```

#### Success Response (HTTP Code 200):

```json
{
  "message": [
    {
      "id": 1,
      "name": "Jane",
      "surname": "Doe",
      "patronym": "Jack",
      "dateOfBirth": "2024-10-24",
      "gender": "female",
      "personId": "1234567890123"
    },
    {
      "id": 2,
      "name": "William",
      "surname": "Cloudwater",
      "patronym": "Richard",
      "dateOfBirth": "2017-12-22",
      "gender": "male",
      "personId": "2017122201234"
    }
  ]
}
```

#### Error Response (HTTP Code 404):

```json
{
  "detail": "Person not found"
}
```

---
Materials created with support from the EU Technical Assistance Project "Bangladesh e-governance (BGD)".