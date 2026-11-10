<?php
/* =====================================================================
   TELA DA COLECAO (Figura 22) - RF8 Visualizar Colecao de Jogadores
   Exibe: Nome, Posicao, Raridade e Quantidade de copias obtidas.
   Tem filtro por posicao, feito em JavaScript puro (sem recarregar).
   Msg8: "Coleção de jogadores exibida em tela" / "Coleção vazia"

   Venda de jogadores: cada carta tem o botao "Vender"; ele abre uma
   confirmacao (colecao.php?vender=ID) e so o botao "Confirmar venda" vende.
   Vende UMA copia por vez (carta repetida perde uma copia) e o usuario
   recebe as moedas de VALOR_VENDA (config.php). A ultima copia de um
   jogador nao pode ser vendida se ele for titular do Meu Time (quebraria a
   escalacao) ou se a colecao ficaria com menos de MINIMO_JOGADORES_COLECAO
   jogadores diferentes (o usuario ficaria sem time).
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

/**
 * Por que esta carta NAO pode ser vendida (texto do aviso), ou null se pode.
 * So a ultima copia tem restricao: copia repetida sempre pode ser vendida.
 */
function motivoParaNaoVender(string $nome, int $copias, bool $ehTitular, int $jogadoresDiferentes): ?string
{
    if ($copias > 1) {
        return null;
    }
    if ($ehTitular) {
        return $nome . ' é titular do seu time. Tire ele da escalação antes de vender.';
    }
    if ($jogadoresDiferentes <= MINIMO_JOGADORES_COLECAO) {
        return 'Sua coleção precisa ter pelo menos ' . MINIMO_JOGADORES_COLECAO
             . ' jogadores diferentes. Venda só cartas repetidas ou abra pacotes para ter mais jogadores.';
    }
    return null;
}

/* =================== VENDA (recebe o POST) ========================== */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('colecao.php');
    }

    $idJogador = (int) ($_POST['id_jogador'] ?? 0);
    $banco = conectar();

    try {
        $banco->beginTransaction();

        // A carta precisa estar na colecao do usuario (FOR UPDATE: duas vendas
        // seguidas da mesma carta nao passam juntas)
        $busca = $banco->prepare(
            'SELECT c.id_colecao, c.quantidade_copias, j.nome, j.forca_geral
             FROM colecao_usuario c
             JOIN jogadores j ON j.id_jogador = c.id_jogador
             WHERE c.id_usuario = ? AND c.id_jogador = ?
             FOR UPDATE'
        );
        $busca->execute([idUsuario(), $idJogador]);
        $carta = $busca->fetch();

        if (!$carta) {
            $banco->rollBack();
            definirAvisoTexto('Essa carta não está mais na sua coleção.', 'erro');
            irPara('colecao.php');
        }

        $copias = (int) $carta['quantidade_copias'];

        // Quantos jogadores diferentes a colecao tem (FOR UPDATE trava as cartas
        // do usuario: duas vendas ao mesmo tempo nao passam juntas do minimo)
        $conta = $banco->prepare('SELECT COUNT(*) FROM colecao_usuario WHERE id_usuario = ? FOR UPDATE');
        $conta->execute([idUsuario()]);
        $motivo = motivoParaNaoVender(
            $carta['nome'], $copias,
            in_array($idJogador, titularesDoMeuTime(idUsuario()), true),
            (int) $conta->fetchColumn()
        );
        if ($motivo !== null) {
            $banco->rollBack();
            definirAvisoTexto($motivo, 'erro');
            irPara('colecao.php');
        }

        if ($copias > 1) {
            $banco->prepare('UPDATE colecao_usuario SET quantidade_copias = quantidade_copias - 1 WHERE id_colecao = ?')
                  ->execute([(int) $carta['id_colecao']]);
        } else {
            $banco->prepare('DELETE FROM colecao_usuario WHERE id_colecao = ?')
                  ->execute([(int) $carta['id_colecao']]);
        }

        $valor = valorDeVenda((int) $carta['forca_geral']);
        $banco->prepare('UPDATE usuario SET saldo_moedas = saldo_moedas + ? WHERE id_usuario = ?')
              ->execute([$valor, idUsuario()]);

        $banco->commit();
    } catch (PDOException $e) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        error_log('Erro na venda: ' . $e->getMessage());
        definirAvisoTexto('Não foi possível vender agora. Tente novamente.', 'erro');
        irPara('colecao.php');
    }

    definirAvisoTexto('Você vendeu ' . $carta['nome'] . ' por ' . $valor . ' moedas.', 'ok');
    irPara('colecao.php');
}

/* =================== COLECAO (RF8) ================================== */
$colecao   = jogadoresDaColecao(idUsuario());
$titulares = titularesDoMeuTime(idUsuario());

// Posicoes que o usuario realmente tem (para montar os botoes de filtro), na
// ordem do campo -- do goleiro ao atacante --, e nao na ordem das cartas
$posicoesDisponiveis = array_values(array_intersect(
    array_keys(POSICOES_COMPATIVEIS), array_column($colecao, 'posicao')
));

// Se o usuario clicou em "Vender", mostramos a confirmacao dessa carta
$idVender    = (int) ($_GET['vender'] ?? 0);
$cartaVender = null;
foreach ($colecao as $c) {
    if ((int) $c['id_jogador'] === $idVender) { $cartaVender = $c; break; }
}

$tituloPagina  = 'Coleção';
/* Voltar: da confirmacao de venda volta para a colecao; da colecao, para o
   Meu Time, que e de onde se chega aqui. */
$mostrarVoltar = $cartaVender ? 'colecao.php' : 'meu_time.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Minha coleção</h1>

<?php if (empty($colecao)): ?>

    <div class="aviso aviso-erro"><?= h(msg('Msg8', 'erro')) ?></div>
    <div class="caixa-vazia">
        Você ainda não tem nenhuma carta.<br><br>
        <a class="botao" href="loja.php">Ir para a loja</a>
    </div>

<?php else: ?>

    <div class="aviso aviso-ok"><?= h(msg('Msg8', 'ok')) ?></div>

    <p class="subtitulo subtitulo-grande">
        <?= h(plural(count($colecao), 'jogador diferente', 'jogadores diferentes')) ?>,
        <?= h(plural((int) array_sum(array_column($colecao, 'quantidade_copias')), 'carta', 'cartas')) ?> no total.
    </p>

    <?php if ($cartaVender):
        $valorVenda  = valorDeVenda((int) $cartaVender['forca_geral']);
        $copiasVenda = (int) $cartaVender['quantidade_copias'];
        $motivoVenda = motivoParaNaoVender(
            $cartaVender['nome'], $copiasVenda,
            in_array((int) $cartaVender['id_jogador'], $titulares, true),
            count($colecao)
        );
    ?>
        <!-- ---------- Confirmacao da venda ---------- -->
        <div class="caixa" style="border-color:var(--azul)">
            <h2>Vender jogador</h2>
            <p class="texto-compra">
                Vender <strong><?= h($cartaVender['nome']) ?></strong>
                (over <?= (int) $cartaVender['forca_geral'] ?>) por
                <strong style="color:var(--amarelo)"><?= $valorVenda ?> moedas</strong>?
            </p>
            <p class="subtitulo" style="margin-top:8px">
                <?php if ($copiasVenda > 1): ?>
                    Você tem <?= $copiasVenda ?> cópias desta carta: fica com <?= $copiasVenda - 1 ?>.
                <?php else: ?>
                    É a sua única cópia: o jogador sai da coleção.
                <?php endif; ?>
            </p>

            <?php if ($motivoVenda !== null): ?>
                <?php /* aviso-fixo: o motivo fica na tela (a classe .aviso some sozinha) */ ?>
                <div class="aviso-fixo"><?= h($motivoVenda) ?></div>
                <a class="botao botao-cinza" href="colecao.php">Voltar</a>
            <?php else: ?>
                <form method="post" action="colecao.php" class="linha-botoes">
                    <?php campoCsrf(); ?>
                    <input type="hidden" name="id_jogador" value="<?= (int) $cartaVender['id_jogador'] ?>">
                    <button type="submit" class="botao botao-verde">Confirmar venda</button>
                    <a class="botao botao-cinza" href="colecao.php">Cancelar</a>
                </form>
            <?php endif; ?>
        </div>
    <?php endif; ?>

    <!-- Filtro por posicao (RF8) -->
    <div class="filtros" id="filtros-posicao">
        <button type="button" class="filtro ativo" data-posicao="todas">Todas</button>
        <?php foreach ($posicoesDisponiveis as $posicao): ?>
            <button type="button" class="filtro" data-posicao="<?= h($posicao) ?>">
                <?= h($posicao) ?>
            </button>
        <?php endforeach; ?>
    </div>

    <div class="grade-cartas" id="grade-colecao">
        <?php foreach ($colecao as $carta):
            $botaoVender = '<div class="carta-rodape"><a class="botao botao-cinza botao-vender" href="colecao.php?vender='
                         . (int) $carta['id_jogador'] . '">Vender por '
                         . valorDeVenda((int) $carta['forca_geral'])
                         . ' <img src="img/moeda.webp?v=2" alt="moedas" class="moeda-botao"></a></div>';
        ?>
            <?php desenharCarta($carta, '', ['posicao' => $carta['posicao']], $botaoVender); ?>
        <?php endforeach; ?>
    </div>

    <script src="js/colecao.js?v=2"></script>

<?php endif; ?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
