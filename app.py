from flask import Flask, jsonify, request
 
app = Flask(__name__)
notes = []
 
@app.get("/health")
def health():
    return jsonify(status="ok", version=2)
 
@app.get("/notes")
def get_notes():
    return jsonify(notes)
 
@app.post("/notes")
def add_note():
    note = {"id": len(notes) + 1, "text": request.json["text"]}
    notes.append(note)
    return jsonify(note), 201
 
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)