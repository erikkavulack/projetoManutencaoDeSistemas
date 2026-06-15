const pool = require('../config/db');

async function listar(req, res) {
  const { tipo, cidade } = req.query;
  let query  = 'SELECT id, nome, email, telefone, endereco, cidade, tipo, criado_em FROM usuarios WHERE 1=1';
  const params = [];

  if (tipo)   { params.push(tipo);          query += ' AND tipo = ?'; }
  if (cidade) { params.push(`%${cidade}%`); query += ' AND cidade LIKE ?'; }
  query += ' ORDER BY nome';

  try {
    const [rows] = await pool.query(query, params);
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao listar usuários.' });
  }
}

async function buscarPorId(req, res) {
  const { id } = req.params;
  try {
    const [rows] = await pool.query(
      'SELECT id, nome, email, telefone, endereco, cidade, tipo, criado_em FROM usuarios WHERE id = ?',
      [id]
    );
    if (!rows.length) return res.status(404).json({ erro: 'Usuário não encontrado.' });
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao buscar usuário.' });
  }
}

async function atualizar(req, res) {
  const { id } = req.params;
  if (req.usuario.id !== parseInt(id)) {
    return res.status(403).json({ erro: 'Você só pode editar seu próprio perfil.' });
  }

  const { nome, email, telefone, endereco, cidade } = req.body;
  try {
    await pool.query(
      `UPDATE usuarios
          SET nome = COALESCE(?, nome),
              email = COALESCE(?, email),
              telefone = COALESCE(?, telefone),
              endereco = COALESCE(?, endereco),
              cidade = COALESCE(?, cidade)
        WHERE id = ?`,
      [nome, email, telefone, endereco, cidade, id]
    );
    const [rows] = await pool.query(
      'SELECT id, nome, email, telefone, endereco, cidade, tipo FROM usuarios WHERE id = ?', [id]
    );
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao atualizar usuário.' });
  }
}

async function excluir(req, res) {
  const { id } = req.params;
  if (req.usuario.id !== parseInt(id)) {
    return res.status(403).json({ erro: 'Você só pode excluir seu próprio perfil.' });
  }

  try {
    const [result] = await pool.query('DELETE FROM usuarios WHERE id = ?', [id]);
    if (result.affectedRows === 0) return res.status(404).json({ erro: 'Usuário não encontrado.' });
    res.json({ mensagem: 'Usuário excluído com sucesso.' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao excluir usuário.' });
  }
}

module.exports = { listar, buscarPorId, atualizar, excluir };