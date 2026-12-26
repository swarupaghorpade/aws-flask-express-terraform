const express = require("express");

const app = express();

const PORT = process.env.PORT || 3000;

const BACKEND_URL =
    process.env.BACKEND_URL || "http://localhost:5000";

app.get("/", async (req, res) => {
    res.send(`
        <html>
        <head>
            <title>AWS Full Stack Application</title>
        </head>
        <body>
            <h1>Express Frontend is Running! - Jenkins CI/CD Updated</h1>
            <p>Welcome to AWS Flask and Express and jenkins Project .</p>
            <a href="/api">Check Flask Backend</a>
        </body>
        </html>
    `);
});

app.get("/api", async (req, res) => {
    try {
        const response = await fetch(`${BACKEND_URL}/api`);

        const data = await response.json();

        res.json(data);

    } catch (error) {
        res.status(500).json({
            error: "Cannot connect to Flask Backend",
            details: error.message
        });
    }
});

app.listen(PORT, "0.0.0.0", () => {
    console.log(`Express running on port ${PORT}`);
});
