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
        $quantos = (int) conectar()->query('SELECT COUNT(*) FROM times_reais')->fetchColumn();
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
<p class="subtitulo">Como você quer jogar?</p>

<form method="post" action="modo.php">
    <?php campoCsrf(); ?>

    <div class="menu-botoes">

        <button type="submit" name="modo" value="Mundo" class="menu-item" style="cursor:pointer">
            <span class="icone icone-traco">
                <svg fill="none" stroke="currentColor" stroke-width="1.6"
                     stroke-linecap="round" stroke-linejoin="round" viewBox="0 0 24 24">
                    <circle cx="12" cy="12" r="9"/>
                    <path d="M3.2 9.5h17.6M3.2 14.5h17.6"/>
                    <path d="M12 3c2.4 2.4 3.6 5.4 3.6 9s-1.2 6.6-3.6 9c-2.4-2.4-3.6-5.4-3.6-9S9.6 5.4 12 3z"/>
                </svg>
            </span>
            <span class="menu-item-texto">
                <span class="menu-item-titulo">Mundo</span>
                <small>Escolha um time real já cadastrado e jogue um amistoso</small>
            </span>
        </button>

        <button type="submit" name="modo" value="Meu Time" class="menu-item" style="cursor:pointer">
            <span class="icone">
                <img src="<?= h(caminhoEscudo($clube['escudo'] ?? '')) ?>" alt=""
                     class="icone-escudo" width="34" height="34" referrerpolicy="no-referrer">
            </span>
            <span class="menu-item-texto">
                <span class="menu-item-titulo">Meu Time</span>
                <small>
                    <?= $clube
                        ? h($clube['nome_time']) . ' — monte o elenco e ganhe moedas'
                        : 'Crie seu clube, monte o elenco com suas cartas e ganhe moedas' ?>
                </small>
            </span>
        </button>

    </div>
</form>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
