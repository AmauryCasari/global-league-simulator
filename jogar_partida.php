<?php
/* =====================================================================
   JOGAR PARTIDA - MODO MEU TIME - RF14
   Aqui o adversario e escolhido ALEATORIAMENTE PELO SISTEMA, com base no
   nivel de forca do time do usuario -- diferente do Amistoso (RF12), em
   que o usuario escolhe o adversario na mao.
   Pos-condicao: a partida credita moedas conforme vitoria/empate/derrota
   (isso acontece no motor de simulacao, em salvarSimulacao()).
   Msg14: "Partida encontrada com sucesso"
        / "Erro ao escolher adversário para o seu time"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

/* So se chega aqui pelo botao "Jogar" da tela Meu Time (formulario POST com
   o token CSRF). Abrir este endereco direto no navegador nao sorteia nada. */
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    irPara('meu_time.php');
}
if (!validarCsrf()) {
    definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
    irPara('meu_time.php');
}

$_SESSION['modo_jogo'] = 'Meu Time';

$clube = timeDoUsuario(idUsuario());
if (!$clube) {
    definirAviso('Msg13', 'erro');
    irPara('criar_time.php');
}

/* ---- Pre-condicao: escalacao completa (RF3) ------------------------ */
$escalacao = carregarEscalacao(idUsuario(), 'Meu Time');
if (!$escalacao || count($escalacao['titulares']) < 11) {
    definirAviso('Msg3', 'erro');       // "Escalação incompleta ou parâmetros ausentes"
    irPara('gerenciar_time.php');
}

/* Forca real do time = media dos 11 titulares escalados agora, JA com o
   desconto de quem esta fora de posicao (por isso o anexarVagas). Assim o
   adversario sorteado corresponde ao time que vai entrar em campo de
   verdade, e nao ao over dos jogadores no papel. */
$forcaUsuario = mediaForca(
    anexarVagas($escalacao['titulares'], $escalacao['esquema_tatico'])
);

/* ---- Sorteio do adversario ----------------------------------------
   1) pega os times reais (menos os Times Especiais e o ultimo adversario);
   2) ordena pela DIFERENCA de forca em relacao ao time do usuario;
   3) fica com os 3 mais parecidos ("times do seu nivel");
   4) sorteia um deles.
   Assim o confronto e sempre equilibrado, mas nunca previsivel. */
try {
    $times = conectar()
        ->query("SELECT t.id_time_real, t.nome_time, t.escudo, t.pais_origem, t.nivel_forca
                 FROM times_reais t LEFT JOIN ligas l ON l.id_liga = t.id_liga
                 WHERE t.disponivel_mundo = 1
                   AND COALESCE(l.nome_liga, '') <> 'Times Especiais'")  // historicos ficam so no Modo Mundo
        ->fetchAll();
} catch (PDOException $e) {
    $times = [];
}

if (empty($times)) {
    definirAviso('Msg14', 'erro');      // "Erro ao escolher adversário para o seu time"
    irPara('meu_time.php');
}

/* Quem o usuario acabou de enfrentar no Meu Time fica fora deste sorteio:
   "jogar de novo" e sempre contra outro adversario. */
$ultimo = conectar()->prepare(
    "SELECT time_visitante FROM simulacoes_partidas
     WHERE id_usuario = ? AND modo_jogo = 'Meu Time'
     ORDER BY id_partida DESC LIMIT 1"
);
$ultimo->execute([idUsuario()]);
$ultimoAdversario = $ultimo->fetchColumn();
if ($ultimoAdversario !== false && count($times) > 1) {
    $times = array_values(array_filter($times, fn($t) => $t['nome_time'] !== $ultimoAdversario));
}

// ordena do mais parecido para o menos parecido
usort($times, function ($a, $b) use ($forcaUsuario) {
    $diferencaA = abs((int) $a['nivel_forca'] - $forcaUsuario);
    $diferencaB = abs((int) $b['nivel_forca'] - $forcaUsuario);
    return $diferencaA <=> $diferencaB;
});

$candidatos  = array_slice($times, 0, min(3, count($times)));
$adversario  = $candidatos[array_rand($candidatos)];

/* ---- Guarda a escolha e segue para a tela de formacoes -------------- */
$_SESSION['adversario_escolhido'] = (int) $adversario['id_time_real'];
$_SESSION['tipo_partida']         = 'Competitiva';   // esta partida PAGA moedas
unset($_SESSION['tatica_adversario'],                // sorteia tatica nova
      $_SESSION['jogo_campeonato']);                 // partida avulsa: nao vale pelo campeonato

definirAviso('Msg14', 'ok');            // "Partida encontrada com sucesso"
irPara('formacoes.php');
