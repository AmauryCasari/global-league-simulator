<?php
/* =====================================================================
   TELA DO MODO (Figura 16) - RF9 Escolher Modo de Jogo
   Opcoes: "Mundo" (times reais) e "Meu Time" (colecao do usuario).
   Pos-condicao: na PRIMEIRA vez que escolher "Meu Time", o sistema
   manda obrigatoriamente para a tela de criacao da identidade do clube.
   Msg9: "Modo de jogo selecionado com sucesso"
       / "Times pré-cadastrados indisponíveis no momento"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('modo.php');
    }

    $modo = $_POST['modo'] ?? '';

    /* ---------------- MODO MUNDO ---------------- */
    if ($modo === 'Mundo') {

        // Pre-condicao: precisa existir time real cadastrado
        $quantos = (int) conectar()->query('SELECT COUNT(*) FROM times_reais WHERE disponivel_mundo = 1')->fetchColumn();
        if ($quantos === 0) {
            definirAviso('Msg9', 'erro');   // "Times pré-cadastrados indisponíveis..."
            irPara('modo.php');
        }

        // Limpa escolhas antigas para comecar uma partida nova
        unset($_SESSION['time_escolhido'], $_SESSION['adversario_escolhido']);
        $_SESSION['modo_jogo'] = 'Mundo';

        definirAviso('Msg9', 'ok');         // "Modo de jogo selecionado com sucesso"
        irPara('mundo_time.php');
    }

    /* ---------------- MODO MEU TIME ---------------- */
    if ($modo === 'Meu Time') {

        $_SESSION['modo_jogo'] = 'Meu Time';
        unset($_SESSION['time_escolhido'], $_SESSION['adversario_escolhido']);

        definirAviso('Msg9', 'ok');

        // Primeira vez? Ainda nao tem clube criado -> vai criar a identidade
        if (timeDoUsuario(idUsuario()) === null) {
            irPara('criar_time.php');
        }
        irPara('meu_time.php');
    }

    definirAvisoTexto('Escolha um modo de jogo válido.', 'erro');
    irPara('modo.php');
}

/* Clube do usuario: usado para mostrar o escudo dele no botao "Meu Time".
   Se ele ainda nao criou um clube, caminhoEscudo('') devolve o escudo
   padrao do sistema. */
$clube = timeDoUsuario(idUsuario());

$tituloPagina  = 'Modo de jogo';
$mostrarVoltar = 'menu.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Modo de jogo</h1>

<form method="post" action="modo.php">
    <?php campoCsrf(); ?>

    <div class="menu-lista">

        <button type="submit" name="modo" value="Mundo" class="menu-linha">
            <span class="menu-linha-icone">
                <img src="img/mundo.webp?v=3" alt="" width="64" height="64">
            </span>
            <span class="menu-linha-titulo">Mundo</span>
        </button>

        <button type="submit" name="modo" value="Meu Time" class="menu-linha">
            <span class="menu-linha-icone">
                <img src="<?= h(caminhoEscudo($clube['escudo'] ?? '')) ?>" alt=""
                     width="34" height="34" referrerpolicy="no-referrer"
                     onerror="this.onerror=null;this.src='img/escudo_padrao.webp'">
            </span>
            <span class="menu-linha-titulo">Meu Time</span>
        </button>

    </div>
</form>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
