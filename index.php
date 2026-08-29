<?php
/* =====================================================================
   TELA DE LOGIN (Figura 14) - RF2
   Esta e a pagina inicial do sistema.
   Msg2: "Login efetuado com sucesso" / "E-mail ou senha incorretos"
   ===================================================================== */

require_once __DIR__ . '/php/includes/funcoes.php';
iniciarSessao();

// Se ja estiver logado, nao precisa fazer login de novo
if (estaLogado()) {
    irPara('menu.php');
}

/* ---- Processa o formulario quando o usuario clica em "Login" ------- */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('index.php');
    }

    $email = trim($_POST['email'] ?? '');
    $senha = $_POST['senha'] ?? '';

    if ($email === '' || $senha === '') {
        definirAvisoTexto('Preencha o e-mail e a senha.', 'erro');
        irPara('index.php');
    }

    // Busca o usuario pelo e-mail
    $consulta = conectar()->prepare(
        'SELECT id_usuario, nome_usuario, senha FROM usuario WHERE email = ?'
    );
    $consulta->execute([$email]);
    $usuario = $consulta->fetch();

    /* password_verify() compara a senha digitada com o hash salvo.
       Se o e-mail nao existir, mostramos a MESMA mensagem de erro:
       assim ninguem descobre quais e-mails estao cadastrados. */
    if ($usuario && password_verify($senha, $usuario['senha'])) {

        // Login OK: cria a sessao
        session_regenerate_id(true);   // novo id de sessao (RNF01)
        $_SESSION['id_usuario']  = (int) $usuario['id_usuario'];
        $_SESSION['nome_usuario'] = $usuario['nome_usuario'];
        $_SESSION['ultima_regeneracao'] = time();
        $_SESSION['ultima_atividade']   = time();

        definirAviso('Msg2', 'ok');    // "Login efetuado com sucesso"
        irPara('menu.php');
    }

    definirAviso('Msg2', 'erro');      // "E-mail ou senha incorretos"
    irPara('index.php');
}

$tituloPagina = 'Login';
$corpoClasse  = 'tela-auth';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<div class="caixa caixa-estreita tela-auth-card">
    <div class="selo-auth" aria-hidden="true">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4">
            <path d="M12 2.6l7.2 2.6v5.8c0 5.2-3.1 8.9-7.2 10.4-4.1-1.5-7.2-5.2-7.2-10.4V5.2z"/>
            <path d="M12 8l1.3 2.7 3 .4-2.2 2.1.5 2.9-2.6-1.4-2.6 1.4.5-2.9-2.2-2.1 3-.4z"/>
        </svg>
    </div>
    <h1>Login</h1>
    <p class="subtitulo">Entre com a sua conta para jogar.</p>

    <form method="post" action="index.php">
        <?php campoCsrf(); ?>

        <label for="email">E-mail</label>
        <input type="email" id="email" name="email" required autofocus
               placeholder="seuemail@exemplo.com">

        <label for="senha">Senha</label>
        <input type="password" id="senha" name="senha" required placeholder="sua senha">

        <button type="submit" class="botao botao-largo">Login</button>
    </form>

    <p class="link-rodape">
        Ainda não tem conta? <a href="cadastro.php">Cadastre-se</a>
    </p>
</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
