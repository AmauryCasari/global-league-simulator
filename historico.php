<?php
/* =====================================================================
   CONSULTAR HISTORICO DE PARTIDAS - RF4
   Exibe: Data e Hora, Tatica Utilizada e Resultado Final.
   Pre-condicao: usuario logado e com pelo menos 1 simulacao realizada.
   Msg4: "Histórico de partidas exibido em tela"
       / "Nenhum histórico de partida encontrado"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

// Busca as partidas SO do usuario logado (RNF01)
$consulta = conectar()->prepare(
    'SELECT id_partida, modo_jogo, tipo_partida, time_mandante, time_visitante,
            placar_mandante, placar_visitante, estatisticas, moedas_ganhas, data_hora
     FROM simulacoes_partidas
     WHERE id_usuario = ?
     ORDER BY data_hora DESC, id_partida DESC'
);
$consulta->execute([idUsuario()]);
$partidas = $consulta->fetchAll();

$tituloPagina  = 'Histórico';
$mostrarVoltar = 'menu.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Histórico de partidas</h1>

<?php if (empty($partidas)): ?>

    <div class="aviso aviso-erro"><?= h(msg('Msg4', 'erro')) ?></div>
    <div class="caixa-vazia">
        Você ainda não simulou nenhuma partida.<br><br>
        <a class="botao" href="modo.php">Jogar agora</a>
    </div>

<?php else: ?>

    <div class="aviso aviso-ok"><?= h(msg('Msg4', 'ok')) ?></div>

    <div class="caixa">
        <table class="tabela">
            <thead>
                <tr>
                    <th>Data e hora</th>
                    <th>Partida</th>
                    <th>Tática utilizada</th>
                    <th>Resultado final</th>
                    <th>Moedas</th>
                </tr>
            </thead>
            <tbody>
            <?php foreach ($partidas as $p):

                $estatisticas = json_decode($p['estatisticas'], true) ?: [];
                $tatica = ($estatisticas['esquema_mandante'] ?? '-')
                        . ' · ' . ($estatisticas['estilo_mandante'] ?? '-');

                $gm = (int) $p['placar_mandante'];
                $gv = (int) $p['placar_visitante'];

                if     ($gm >  $gv) { $sigla = 'V'; $classe = 'tag-v'; }
                elseif ($gm === $gv) { $sigla = 'E'; $classe = 'tag-e'; }
                else                 { $sigla = 'D'; $classe = 'tag-d'; }
            ?>
                <?php /* data-rotulo: em telas pequenas o CSS esconde o cabecalho
                         da tabela e usa esse texto como etiqueta de cada linha,
                         transformando cada partida num cartao empilhado. */ ?>
                <tr>
                    <td data-rotulo="Data e hora"><?= h(date('d/m/Y H:i', strtotime($p['data_hora']))) ?></td>
                    <td data-rotulo="Partida">
                        <span>
                            <a href="partida.php?id=<?= (int) $p['id_partida'] ?>">
                                <?= h($p['time_mandante']) ?> × <?= h($p['time_visitante']) ?>
                            </a>
                            <div style="font-size:11px;color:var(--texto-fraco)">
                                <?= h($p['modo_jogo']) ?> · <?= h($p['tipo_partida']) ?>
                            </div>
                        </span>
                    </td>
                    <td data-rotulo="Tática"><?= h($tatica) ?></td>
                    <td data-rotulo="Resultado">
                        <span>
                            <strong><?= $gm ?> × <?= $gv ?></strong>
                            <span class="<?= $classe ?>">(<?= $sigla ?>)</span>
                        </span>
                    </td>
                    <td data-rotulo="Moedas">
                        <?php if ((int) $p['moedas_ganhas'] > 0): ?>
                            <span style="color:var(--amarelo);font-weight:700">
                                +<?= (int) $p['moedas_ganhas'] ?>
                            </span>
                        <?php else: ?>
                            <span style="color:var(--texto-fraco)">—</span>
                        <?php endif; ?>
                    </td>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>

    <p class="subtitulo">
        Total de <?= count($partidas) ?> partida(s) simulada(s).
        V = vitória, E = empate, D = derrota (do seu ponto de vista).
    </p>

<?php endif; ?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>
