from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.route("/")
def home():
    return jsonify({
        "message": "Flask Backend is Running!",
        "status": "Success"
    })

@app.route("/api")
def api():
    return jsonify({
        "application": "Flask Backend",
        "language": "Python",
        "port": 5000
    })

if __name__ == "__main__":
    app.run(
        host="0.0.0.0",
        port=int(os.environ.get("PORT", 5000))
    )
