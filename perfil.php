<?php
/* =====================================================================
   GERENCIAR USUARIO - RF11
   Formulario: Nome de usuario (obrig.), E-mail (obrig.),
               Nova Senha (opcional), Foto de perfil (opcional).
   Msg11: "Dados do perfil alterados com sucesso"
        / "E-mail já em uso por outro usuário"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

$usuario = usuarioAtual();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('perfil.php');
    }

    $nome      = trim($_POST['nome_usuario'] ?? '');
    $email     = trim($_POST['email'] ?? '');
    $novaSenha = $_POST['nova_senha'] ?? '';

    if ($nome === '' || $email === '') {
        definirAvisoTexto('Nome de usuário e e-mail são obrigatórios.', 'erro');
        irPara('perfil.php');
    }
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        definirAvisoTexto('Digite um e-mail válido.', 'erro');
        irPara('perfil.php');
    }
    // mesmos limites das colunas do banco (e do maxlength do formulario)
    if (mb_strlen($nome) > 50 || mb_strlen($email) > 100) {
        definirAvisoTexto('O nome pode ter até 50 caracteres e o e-mail até 100.', 'erro');
        irPara('perfil.php');
    }

    $banco = conectar();

    // ---- O e-mail novo ja pertence a OUTRO usuario?
    $verifica = $banco->prepare('SELECT id_usuario FROM usuario WHERE email = ? AND id_usuario <> ?');
    $verifica->execute([$email, idUsuario()]);
    if ($verifica->fetch()) {
        definirAviso('Msg11', 'erro');   // "E-mail já em uso por outro usuário"
        irPara('perfil.php');
    }

    // ---- Foto de perfil (opcional): o campo ja vem preenchido com a foto atual,
    //      entao deixar em branco e pedir para voltar a foto padrao
    $foto = validarUrlImagem($_POST['foto_perfil'] ?? '', 'perfil.php') ?? 'avatar.webp';

    // ---- Monta o UPDATE (a senha so entra se o usuario digitou uma nova)
    if ($novaSenha !== '') {
        if (strlen($novaSenha) < 4) {
            definirAvisoTexto('A nova senha precisa ter pelo menos 4 caracteres.', 'erro');
            irPara('perfil.php');
        }
        $atualiza = $banco->prepare(
            'UPDATE usuario SET nome_usuario = ?, email = ?, senha = ?, foto_perfil = ?
             WHERE id_usuario = ?'
        );
        $atualiza->execute([$nome, $email, password_hash($novaSenha, PASSWORD_DEFAULT), $foto, idUsuario()]);
    } else {
        $atualiza = $banco->prepare(
            'UPDATE usuario SET nome_usuario = ?, email = ?, foto_perfil = ?
             WHERE id_usuario = ?'
        );
        $atualiza->execute([$nome, $email, $foto, idUsuario()]);
    }

    $_SESSION['nome_usuario'] = $nome;
    definirAviso('Msg11', 'ok');         // "Dados do perfil alterados com sucesso"
    irPara('perfil.php');
}

$tituloPagina  = 'Meu perfil';
$mostrarVoltar = 'menu.php';
require __DIR__ . '/php/includes/cabecalho.php';

?>

<!-- Coluna estreita centralizada na pagina: o titulo acompanha a caixa,
     senao ele ficaria colado na esquerda e a caixa no meio. -->
<div class="coluna-centrada">

<h1>Meu perfil</h1>
<p class="subtitulo">Altere seus dados de usuário.</p>

<div class="caixa">

    <div style="text-align:center;margin-bottom:10px">
        <img src="<?= h(caminhoFotoPerfil($usuario)) ?>" alt="Foto de perfil" width="90" height="90"
             referrerpolicy="no-referrer" onerror="this.onerror=null;this.src='img/avatar.webp'"
             style="width:90px;height:90px;border-radius:var(--canto);object-fit:cover">
    </div>

    <form method="post" action="perfil.php">
        <?php campoCsrf(); ?>

        <label for="nome_usuario">Nome de usuário <small>(obrigatório)</small></label>
        <input type="text" id="nome_usuario" name="nome_usuario" maxlength="50" required
               value="<?= h($usuario['nome_usuario']) ?>">

        <label for="email">E-mail <small>(obrigatório)</small></label>
        <input type="email" id="email" name="email" maxlength="100" required
               value="<?= h($usuario['email']) ?>">

        <label for="nova_senha">Nova senha <small>(opcional: deixe em branco para manter a atual)</small></label>
        <input type="password" id="nova_senha" name="nova_senha" placeholder="••••••">

        <label for="foto_perfil">Foto de perfil <small>(opcional: endereço de uma imagem; em branco, fica a foto padrão)</small></label>
        <input type="url" id="foto_perfil" name="foto_perfil" maxlength="255"
               placeholder="https://exemplo.com/minha-foto.jpg"
               value="<?= str_starts_with($usuario['foto_perfil'], 'http') ? h($usuario['foto_perfil']) : '' ?>">

        <button type="submit" class="botao botao-largo">Salvar alterações</button>
    </form>

    <p class="link-rodape">
        Cadastrado em <?= h(date('d/m/Y', strtotime($usuario['data_cadastro']))) ?>
    </p>
</div>

</div><!-- /coluna-centrada -->

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
