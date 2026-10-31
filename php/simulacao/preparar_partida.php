<?php
/* =====================================================================
   PREPARACAO DA PARTIDA
   Junta, a partir da sessao e do banco, tudo o que o motor de simulacao
   precisa: os dois times, seus 11 titulares, o esquema tatico e o estilo.
   Usado pela tela de comparacao (Figura 20) e pela tela da partida
   (Figura 21), para as duas mostrarem exatamente os mesmos times.
   ===================================================================== */

require_once __DIR__ . '/../includes/funcoes.php';

/**
 * Monta os dados dos dois times da partida atual.
 *
 * @return array|null null quando falta alguma informacao na sessao
 */
function prepararTimesDaPartida(): ?array
{
    $modo = $_SESSION['modo_jogo'] ?? '';
    $tipo = $_SESSION['tipo_partida'] ?? 'Amistoso';

    if (empty($_SESSION['adversario_escolhido'])) {
        return null;
    }

    /* O adversario guardado precisa ser do modo atual: amistoso so no Mundo;
       partida avulsa (Competitiva) e de campeonato so no Meu Time. Se o
       usuario trocou de modo no meio do caminho, o adversario antigo e
       descartado e ele escolhe outro. */
    $tiposDoModo = ['Mundo' => ['Amistoso'], 'Meu Time' => ['Competitiva', 'Campeonato']];
    if (!in_array($tipo, $tiposDoModo[$modo] ?? [], true)) {
        unset($_SESSION['adversario_escolhido'], $_SESSION['tatica_adversario'], $_SESSION['jogo_campeonato']);
        return null;
    }

    $idAdversario = (int) $_SESSION['adversario_escolhido'];

    // ---- Dados do time adversario (sempre um time real)
    $busca = conectar()->prepare('SELECT * FROM times_reais WHERE id_time_real = ?');
    $busca->execute([$idAdversario]);
    $timeAdversario = $busca->fetch();

    if (!$timeAdversario) {
        return null;
    }

    /* A tatica do adversario e definida uma vez e guardada na sessao,
       para a tela de comparacao e a tela da partida mostrarem a mesma. */
    if (empty($_SESSION['tatica_adversario'])) {
        $esquemasPossiveis = array_keys(ESQUEMAS);
        $estilosPossiveis  = array_keys(ESTILOS);
        // O esquema e o que melhor encaixa no elenco do adversario; o estilo ainda e sorteado
        $esquemaDoAdversario = $timeAdversario['esquema_padrao'] ?? '';
        $_SESSION['tatica_adversario'] = [
            'esquema' => isset(ESQUEMAS[$esquemaDoAdversario])
                ? $esquemaDoAdversario
                : $esquemasPossiveis[array_rand($esquemasPossiveis)],
            'estilo'  => $estilosPossiveis[array_rand($estilosPossiveis)],
        ];
    }
    $taticaAdversario = $_SESSION['tatica_adversario'];

    $visitante = [
        'nome'      => $timeAdversario['nome_time'],
        'escudo'    => $timeAdversario['escudo'],
        'pais'      => $timeAdversario['pais_origem'],
        'cor'       => $timeAdversario['cor_principal'] ?? '#8d9287',
        'esquema'   => $taticaAdversario['esquema'],
        'estilo'    => $taticaAdversario['estilo'],
        'titulares' => [],
    ];

    $visitante['titulares'] = array_values(
        montarEscalacaoAutomatica(jogadoresDoTime($idAdversario), $visitante['esquema'])
    );

    /* ================= MODO MUNDO ================= */
    if ($modo === 'Mundo') {

        if (empty($_SESSION['time_escolhido'])) {
            return null;
        }

        $busca->execute([(int) $_SESSION['time_escolhido']]);
        $timeUsuario = $busca->fetch();
        if (!$timeUsuario) {
            return null;
        }

        $esquema = $_SESSION['esquema_tatico'] ?? '4-4-2';
        $estilo  = $_SESSION['estilo_jogo']    ?? 'Equilibrado';
        if (!isset(ESQUEMAS[$esquema])) { $esquema = '4-4-2'; }
        if (!isset(ESTILOS[$estilo]))   { $estilo  = 'Equilibrado'; }

        /* Os titulares sao os que o usuario confirmou na tela de escalacao
           (Figura 19), onde ele pode trocar quem joga em cada posicao.
           Quando ainda nao ha uma escalacao salva que sirva -- primeira
           partida, ou o usuario trocou de time ou de esquema --, o sistema
           escala automaticamente os melhores do elenco. */
        $elencoUsuario = jogadoresDoTime((int) $timeUsuario['id_time_real']);
        $titulares     = titularesSalvosDoMundo(idUsuario(), $elencoUsuario, $esquema);

        if ($titulares === null) {
            $titulares = array_values(montarEscalacaoAutomatica($elencoUsuario, $esquema));
        }

        $mandante = [
            'nome'      => $timeUsuario['nome_time'],
            'escudo'    => $timeUsuario['escudo'],
            'pais'      => $timeUsuario['pais_origem'],
            'cor'       => $timeUsuario['cor_principal'] ?? '#c9962f',
            'esquema'   => $esquema,
            'estilo'    => $estilo,
            'titulares' => $titulares,
        ];

        return ['modo' => 'Mundo', 'tipo' => $tipo,
                'mandante' => $mandante, 'visitante' => $visitante];
    }

    /* ================= MODO MEU TIME ================= */
    if ($modo === 'Meu Time') {

        $clube = timeDoUsuario(idUsuario());
        if (!$clube) {
            return null;
        }

        // Os titulares aqui foram escolhidos pelo usuario (Figuras 26-28)
        $escalacaoSalva = carregarEscalacao(idUsuario(), 'Meu Time');
        if (!$escalacaoSalva || count($escalacaoSalva['titulares']) < 11) {
            return null;   // escalacao incompleta -> quem chamou mostra a Msg3 de erro
        }

        /* Suspensao: quem foi expulso na ultima partida do Meu Time nao
           joga esta; o melhor reserva entra no lugar (so nesta partida). */
        [$titularesDaPartida, $trocasSuspensao] = trocarSuspensos(
            anexarVagas($escalacaoSalva['titulares'], $escalacaoSalva['esquema_tatico']),
            jogadoresDaColecao(idUsuario()),
            jogadoresSuspensos(idUsuario())
        );

        $mandante = [
            'nome'      => $clube['nome_time'],
            'escudo'    => $clube['escudo'],
            'pais'      => 'Seu clube',
            'cor'       => $clube['cor_principal'],
            'esquema'   => $escalacaoSalva['esquema_tatico'],
            'estilo'    => $escalacaoSalva['estilo_jogo'],
            /* A escalacao vem do banco na ordem das vagas, mas sem dizer
               qual vaga e qual. anexarVagas() faz essa ligacao, senao o
               motor nao teria como saber quem esta fora de posicao. */
            'titulares' => $titularesDaPartida,
        ];

        return ['modo' => 'Meu Time', 'tipo' => $tipo,
                'mandante' => $mandante, 'visitante' => $visitante,
                'suspensoes' => $trocasSuspensao];
    }

    return null;
}
