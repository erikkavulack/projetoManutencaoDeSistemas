const pool = require('../config/db');

async function listar(req, res) {
  const { busca, cidade } = req.query;
  let query  = 'SELECT * FROM vw_prestadores WHERE 1=1';
  const params = [];

  if (cidade) { params.push(`%${cidade}%`); query += ' AND cidade LIKE ?'; }
  if (busca)  { params.push(`%${busca}%`);  query += ' AND (nome LIKE ? OR descricoes LIKE ?)'; params.push(`%${busca}%`); }
  query += ' ORDER BY nome';

  try {
    const [rows] = await pool.query(query, params);
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao listar prestadores.' });
  }
}

async function buscarPorId(req, res) {
  const { id } = req.params;
  try {
    const [rows] = await pool.query('SELECT * FROM vw_prestadores WHERE id = ?', [id]);
    if (!rows.length) return res.status(404).json({ erro: 'Prestador não encontrado.' });
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao buscar prestador.' });
  }
}

async function cadastrarServico(req, res) {
  const { preco, descricao, horario } = req.body;
  const prestador_id = req.usuario.id;

  if (!preco) return res.status(400).json({ erro: 'Preço é obrigatório.' });

  try {
    const [result] = await pool.query(
      'INSERT INTO servicos (prestador_id, preco, descricao, horario) VALUES (?, ?, ?, ?)',
      [prestador_id, preco, descricao, horario]
    );
    const [rows] = await pool.query('SELECT * FROM servicos WHERE id = ?', [result.insertId]);
    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao cadastrar serviço.' });
  }
}

async function atualizarServico(req, res) {
  const { id } = req.params;
  const { preco, descricao, horario } = req.body;
  const prestador_id = req.usuario.id;

  try {
    const [result] = await pool.query(
      `UPDATE servicos
          SET preco = COALESCE(?, preco),
              descricao = COALESCE(?, descricao),
              horario = COALESCE(?, horario)
        WHERE id = ? AND prestador_id = ?`,
      [preco, descricao, horario, id, prestador_id]
    );
    if (result.affectedRows === 0) return res.status(404).json({ erro: 'Serviço não encontrado.' });
    const [rows] = await pool.query('SELECT * FROM servicos WHERE id = ?', [id]);
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao atualizar serviço.' });
  }
}

module.exports = { listar, buscarPorId, cadastrarServico, atualizarServico };