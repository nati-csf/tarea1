import { getDB } from "../db.js";
const db = getDB();

export function createNote(req, res) {
  const { title, content } = req.body;
  const userId = req.user.id;

  db.run(
    "INSERT INTO notes (title, content, user_id) VALUES (?, ?, ?)",
    [title, content, userId],
    function (err) {
      if (err) return res.status(500).json({ error: "Error al crear nota" });
      res.json({ id: this.lastID, title, content });
    }
  );
}

export function getNotes(req, res) {
  const userId = req.user.id;

  db.all("SELECT * FROM notes WHERE user_id = ?", [userId], (err, rows) => {
    if (err) return res.status(500).json({ error: "Error al obtener notas" });
    res.json(rows);
  });
}

export function updateNote(req, res) {
  const { id } = req.params;
  const { title, content } = req.body;
  const userId = req.user.id;

  db.run(
    "UPDATE notes SET title = ?, content = ? WHERE id = ? AND user_id = ?",
    [title, content, id, userId],
    function (err) {
      if (err) return res.status(500).json({ error: "Error al actualizar nota" });
      if (this.changes === 0) {
        return res.status(404).json({ error: "Nota no encontrada o no autorizada" });
      }
      res.json({ success: true });
    }
  );
}

export function deleteNote(req, res) {
  const { id } = req.params;
  const userId = req.user.id;

  db.run("DELETE FROM notes WHERE id = ? AND user_id = ?", [id, userId], function (err) {
    if (err) return res.status(500).json({ error: "Error al eliminar nota" });
    if (this.changes === 0) {
      return res.status(404).json({ error: "Nota no encontrada o no autorizada" });
    }
    res.json({ success: true });
  });
}
