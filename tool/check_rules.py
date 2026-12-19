"""Перевіряє Security Rules справжніми запитами від імені двох користувачів.

Firestore — у хмарі, Storage — у локальному емуляторі (порт 9199).
Запуск: EMAIL_A=... PASSWORD_A=... EMAIL_B=... PASSWORD_B=... python3 tool/check_rules.py
Лише стандартна бібліотека. Токени й паролі на екран не виводяться.
"""
import json
import os
import urllib.error
import urllib.parse
import urllib.request

API_KEY = "AIzaSyDQCgG5T405NVdJJ3u8B0QG86lu2fQ1pgc"  # публічний web API key Firebase
DOCS = ("https://firestore.googleapis.com/v1/projects/zakushniak-lr11"
        "/databases/(default)/documents")
BUCKET = "http://127.0.0.1:9199/v0/b/zakushniak-lr11.firebasestorage.app/o"


def call(method, url, token=None, body=None, raw=None, scheme="Bearer",
         content_type="application/json"):
    """Повертає (код, JSON-відповідь або None)."""
    data = raw if raw is not None else (
        json.dumps(body).encode() if body is not None else None)
    request = urllib.request.Request(url, data=data, method=method)
    if data is not None:
        request.add_header("Content-Type", content_type)
    if token:
        request.add_header("Authorization", f"{scheme} {token}")
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            text = response.read().decode()
            return response.status, json.loads(text) if text else None
    except urllib.error.HTTPError as error:
        text = error.read().decode()
        try:
            return error.code, json.loads(text)
        except ValueError:
            return error.code, None


def sign_in(email, password):
    url = ("https://identitytoolkit.googleapis.com/v1/"
           f"accounts:signInWithPassword?key={API_KEY}")
    _, data = call("POST", url, body={
        "email": email, "password": password, "returnSecureToken": True})
    return data["idToken"], data["localId"]


def show(step, result, expected):
    status, data = result
    reason = ""
    if status >= 400 and isinstance(data, dict):
        reason = data.get("error", {}).get("status", "")
    mark = "OK " if status == expected else "!!!"
    print(f"{mark} {step:<44} -> {status} {reason}")


def string(value):
    return {"stringValue": value}


def main():
    token_a, uid_a = sign_in(os.environ["EMAIL_A"], os.environ["PASSWORD_A"])
    token_b, uid_b = sign_in(os.environ["EMAIL_B"], os.environ["PASSWORD_B"])
    print(f"A = {os.environ['EMAIL_A']} (uid {uid_a[:6]}…)")
    print(f"B = {os.environ['EMAIL_B']} (uid {uid_b[:6]}…)\n")

    # Будь-який запис користувача A.
    query = {"structuredQuery": {
        "from": [{"collectionId": "posts"}],
        "where": {"fieldFilter": {"field": {"fieldPath": "ownerId"},
                                  "op": "EQUAL", "value": string(uid_a)}},
        "limit": 1}}
    _, found = call("POST", DOCS + ":runQuery", token_a, query)
    doc = found[0]["document"]
    url = "https://firestore.googleapis.com/v1/" + doc["name"]
    title = doc["fields"]["title"]["stringValue"]
    print(f"Firestore, документ A: «{title}»")

    def patch(token, field, value):
        mask = "?updateMask.fieldPaths=" + field
        return call("PATCH", url + mask, token,
                    {"fields": {field: string(value)}})

    show("без входу: читання posts", call("GET", DOCS + "/posts"), 403)
    show("B: читання posts", call("GET", DOCS + "/posts", token_b), 200)
    show("B: змінити заголовок запису A", patch(token_b, "title", "B"), 403)
    show("B: видалити запис A", call("DELETE", url, token_b), 403)
    fake = {"fields": {"title": string("Підробка"), "text": string(""),
                       "ownerId": string(uid_a), "ownerEmail": string("a")}}
    show("B: створити запис з ownerId = A",
         call("POST", DOCS + "/posts", token_b, fake), 403)
    show("A: змінити свій запис (той самий заголовок)",
         patch(token_a, "title", title), 200)
    show("A: передати свій запис B (ownerId = B)",
         patch(token_a, "ownerId", uid_b), 403)

    print("\nStorage (локальний емулятор):")
    jpeg = b"\xff\xd8\xff\xe0" + b"0" * 1000

    def upload(token, uid, content_type="image/jpeg"):
        name = urllib.parse.quote(f"users/{uid}/posts/check.jpg", safe="")
        return call("POST", f"{BUCKET}?name={name}", token, raw=jpeg,
                    scheme="Firebase", content_type=content_type)

    own = BUCKET + "/" + urllib.parse.quote(
        f"users/{uid_b}/posts/check.jpg", safe="")
    show("B: завантажити фото в папку A", upload(token_b, uid_a), 403)
    show("B: завантажити текстовий файл у свою папку",
         upload(token_b, uid_b, "text/plain"), 403)
    show("B: завантажити фото у свою папку", upload(token_b, uid_b), 200)
    show("A: видалити фото B",
         call("DELETE", own, token_a, scheme="Firebase"), 403)
    show("B: видалити своє фото",
         call("DELETE", own, token_b, scheme="Firebase"), 204)


if __name__ == "__main__":
    main()
