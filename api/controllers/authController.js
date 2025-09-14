import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import { getDB } from "../db.js";

const db = getDB();
const JWT_SECRET = process.env.JWT_SECRET || "supersecret";

export function register(req, res) {
  const { username, password } = req.body;

  const hashed = bcrypt.hashSync(password, 10);

  db.run(
    "INSERT INTO users (username, password) VALUES (?, ?)",
    [username, hashed],
    function (err) {
      if (err) {
        return res.status(400).json({ error: "Usuario ya existe o error en DB" });
      }
      res.json({ message: "Usuario registrado con éxito" });
    }
  );
}

export function login(req, res) {
  const { username, password } = req.body;

  db.get("SELECT * FROM users WHERE username = ?", [username], (err, user) => {
    if (err || !user) {
      return res.status(400).json({ error: "Usuario no encontrado" });
    }

    const isValid = bcrypt.compareSync(password, user.password);
    if (!isValid) return res.status(401).json({ error: "Contraseña incorrecta" });

    const token = jwt.sign({ id: user.id }, JWT_SECRET, { expiresIn: "1h" });
    res.json({ token });
  });
}
