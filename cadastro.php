<?php
/* =====================================================================
   TELA DE CADASTRO DE USUARIO (Figura 13) - RF1
   Campos obrigatorios: Nome de Usuario, E-mail e Senha.
   Pre-condicao: nao pode existir cadastro anterior com o mesmo e-mail.
   Pos-condicao: usuario cadastrado vai direto para o menu principal.
   Msg1: "Usuário cadastrado com sucesso" / "E-mail já cadastrado no sistema"
   ===================================================================== */

require_once __DIR__ . '/php/includes/funcoes.php';
iniciarSessao();

if (estaLogado()) {
    irPara('menu.php');
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('cadastro.php');
    }

    $nome  = trim($_POST['nome_usuario'] ?? '');
    $email = trim($_POST['email'] ?? '');
    $senha = $_POST['senha'] ?? '';

    // ---- Validacoes simples, com mensagens em linguagem clara (RNF02)
    if ($nome === '' || $email === '' || $senha === '') {
        definirAvisoTexto('Preencha nome de usuário, e-mail e senha.', 'erro');
        irPara('cadastro.php');
    }
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        definirAvisoTexto('Digite um e-mail válido.', 'erro');
        irPara('cadastro.php');
    }
    // mesmos limites das colunas do banco (e do maxlength do formulario)
    if (mb_strlen($nome) > 50 || mb_strlen($email) > 100) {
        definirAvisoTexto('O nome pode ter até 50 caracteres e o e-mail até 100.', 'erro');
        irPara('cadastro.php');
    }
    if (strlen($senha) < 4) {
        definirAvisoTexto('A senha precisa ter pelo menos 4 caracteres.', 'erro');
        irPara('cadastro.php');
    }

    $banco = conectar();

    // ---- Pre-condicao do RF1: e-mail nao pode existir
    $verifica = $banco->prepare('SELECT id_usuario FROM usuario WHERE email = ?');
    $verifica->execute([$email]);
    if ($verifica->fetch()) {
        definirAviso('Msg1', 'erro');      // "E-mail já cadastrado no sistema"
        irPara('cadastro.php');
    }

    /* password_hash() transforma a senha num "hash" impossivel de
       ler de volta. E isso que vai para o banco (RNF01 - Seguranca). */
    $senhaHash = password_hash($senha, PASSWORD_DEFAULT);

    // ---- Foto de perfil (opcional): quem nao informar fica com o avatar padrao
    $foto = validarUrlImagem($_POST['foto_perfil'] ?? '', 'cadastro.php') ?? 'avatar.webp';

    /* O usuario e o elenco inicial sao gravados juntos (RNF01): sem o elenco,
       o usuario novo abriria o "Meu Time" com a colecao vazia e nao
       conseguiria escalar ninguem. */
    try {
        $banco->beginTransaction();
        $insere = $banco->prepare(
            'INSERT INTO usuario (nome_usuario, email, senha, foto_perfil, saldo_moedas, data_cadastro)
             VALUES (?, ?, ?, ?, ?, ?)'
        );
        $insere->execute([
            $nome, $email, $senhaHash, $foto,
            MOEDAS_INICIAIS, date('Y-m-d H:i:s')
        ]);
        $idNovo = (int) $banco->lastInsertId();
        darElencoInicial($idNovo);
        $banco->commit();
    } catch (PDOException $e) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        /* Se duas pessoas tentarem cadastrar o mesmo e-mail no mesmo
           instante, a chave UNIQUE do banco barra a segunda (RNF01). */
        definirAviso('Msg1', 'erro');
        irPara('cadastro.php');
    }

    // ---- Pos-condicao do RF1: ja entra logado e vai para o menu
    session_regenerate_id(true);
    $_SESSION['id_usuario'] = $idNovo;
    $_SESSION['ultima_regeneracao'] = time();
    $_SESSION['ultima_atividade']   = time();

    definirAviso('Msg1', 'ok');            // "Usuário cadastrado com sucesso"
    irPara('menu.php');
}

$tituloPagina = 'Cadastro';
$corpoClasse  = 'tela-auth';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<div class="caixa caixa-estreita tela-auth-card">
    <div class="selo-auth" aria-hidden="true">
        <img src="img/comp_transparente.webp" alt="" width="720" height="240">
    </div>
    <h1>Cadastro</h1>
    <p class="subtitulo">Crie sua conta para começar a simular partidas.</p>

    <form method="post" action="cadastro.php">
        <?php campoCsrf(); ?>

        <label for="nome_usuario">Nome de usuário</label>
        <input type="text" id="nome_usuario" name="nome_usuario" required autofocus
               maxlength="50" placeholder="como você quer ser chamado">

        <label for="email">E-mail</label>
        <input type="email" id="email" name="email" required
               maxlength="100" placeholder="seuemail@exemplo.com">

        <label for="senha">Senha</label>
        <input type="password" id="senha" name="senha" required
               placeholder="mínimo de 4 caracteres">

        <label for="foto_perfil">Foto de perfil <small>(opcional: endereço de uma imagem)</small></label>
        <input type="url" id="foto_perfil" name="foto_perfil" maxlength="255"
               placeholder="https://exemplo.com/minha-foto.jpg">

        <button type="submit" class="botao botao-largo">Cadastrar</button>
    </form>

    <p class="link-rodape">
        Já possui login? <a href="index.php">Entrar</a>
    </p>
</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
