const express = require('express');
const router  = express.Router();

const { autenticar, exigirTipo } = require('../middlewares/authMiddleware');

const authCtrl         = require('../controllers/authController');
const usuariosCtrl     = require('../controllers/usuariosController');
const prestadoresCtrl  = require('../controllers/prestadoresController');
const contratacoesCtrl = require('../controllers/contratacoesController');

router.post('/auth/cadastro', authCtrl.cadastrar);
router.post('/auth/login',    authCtrl.login);

router.get   ('/usuarios',     autenticar, usuariosCtrl.listar);
router.get   ('/usuarios/:id', autenticar, usuariosCtrl.buscarPorId);
router.put   ('/usuarios/:id', autenticar, usuariosCtrl.atualizar);
router.delete('/usuarios/:id', autenticar, usuariosCtrl.excluir);

router.get('/prestadores',     prestadoresCtrl.listar);
router.get('/prestadores/:id', prestadoresCtrl.buscarPorId);
router.post('/prestadores/servico',     autenticar, exigirTipo('prestador'), prestadoresCtrl.cadastrarServico);
router.put ('/prestadores/servico/:id', autenticar, exigirTipo('prestador'), prestadoresCtrl.atualizarServico);

router.post  ('/contratacoes',                autenticar, exigirTipo('cliente'),   contratacoesCtrl.contratar);
router.get   ('/contratacoes/minhas',         autenticar, exigirTipo('cliente'),   contratacoesCtrl.minhasContratacoes);
router.get   ('/contratacoes/clientes',       autenticar, exigirTipo('prestador'), contratacoesCtrl.clientesContratantes);
router.patch ('/contratacoes/:id/reagendar',  autenticar, exigirTipo('cliente'),   contratacoesCtrl.reagendar);
router.patch ('/contratacoes/:id/cancelar',   autenticar,                          contratacoesCtrl.cancelar);
router.patch ('/contratacoes/:id/concluir',   autenticar, exigirTipo('prestador'), contratacoesCtrl.concluir);
router.get   ('/contratacoes/:id/status',     autenticar,                          contratacoesCtrl.consultarStatus);

module.exports = router;