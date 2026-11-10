/* =====================================================================
   CAMPO INTERATIVO DA ESCALACAO
   Usado em duas telas: "Gerenciar Time" no Modo Meu Time (Figuras 26 a
   28) e "Escalacao" no Modo Mundo (Figura 19).
   O que este arquivo faz:
   1) desenha os 11 lugares do campo conforme o esquema tatico;
   2) ao clicar num lugar, abre o painel lateral com os jogadores da
      colecao/elenco que servem para aquela posicao;
   3) ao escolher um jogador, coloca ele naquele lugar;
   4) monta a lista de titulares e preenche o campo escondido que o
      formulario "Confirmar" envia para o PHP.

   As variaveis VAGAS, COLECAO, COMPATIVEIS, PENALIDADES, ESCALACAO_INICIAL,
   COR_TIME e ESTILOS_TEXTO vem do PHP (json_encode) na propria pagina que
   carrega este arquivo. As funcoes esc(), rgbDe(), luminanciaDe() e
   corDoNumero() vem de js/geral.js.
   No Modo Mundo a COLECAO e o elenco do time real escolhido; no Modo Meu
   Time sao as cartas do usuario. O resto da logica e igual nos dois.
   ===================================================================== */

/* escalacao[vaga] = id do jogador (ou null se a vaga estiver vazia) */
let escalacao = VAGAS.map(function (vaga, indice) {
    const salvo = ESCALACAO_INICIAL[indice];
    return salvo ? Number(salvo) : null;
});

let vagaAberta = null;   // qual vaga o painel lateral esta editando

// Elementos da tela
const areaCampo     = document.getElementById('area-campo');
const listaTitulares = document.getElementById('lista-titulares');
const resumo        = document.getElementById('resumo-escalacao');
const campoTitulares = document.getElementById('campo-titulares');
const painel        = document.getElementById('painel-jogadores');
const painelTitulo  = document.getElementById('painel-titulo');
const painelSub     = document.getElementById('painel-subtitulo');
const painelLista   = document.getElementById('painel-lista');

/* Acha um jogador da colecao pelo id */
function acharJogador(id) {
    return COLECAO.find(function (j) { return j.id === id; }) || null;
}

/* Encurta o nome para caber embaixo da camisa: "Rodrigo Garro" -> "R. Garro" */
function nomeCurto(nome) {
    const partes = nome.trim().split(/\s+/);
    if (partes.length === 1) { return partes[0]; }
    return partes[0].charAt(0) + '. ' + partes[partes.length - 1];
}

/* Over que o jogador realmente tem NA VAGA em que for escalado.
   E a mesma regra do forcaNaPosicao() do PHP -- os numeros do desconto
   vem de la (constante PENALIDADES), para nao existirem duas versoes. */
function forcaNaPosicao(forca, posicaoJogador, posicaoVaga, posicoesSecundarias) {
    posicoesSecundarias = posicoesSecundarias || [];

    // Na posicao certa (natural ou secundaria) o over e o total, sem desconto
    if (posicaoJogador === posicaoVaga || posicoesSecundarias.indexOf(posicaoVaga) !== -1) {
        return forca;
    }
    // goleiro na linha (ou jogador de linha no gol): o pior caso
    if (posicaoJogador === 'GOL' || posicaoVaga === 'GOL') {
        return Math.max(PENALIDADES.minima, forca - PENALIDADES.goleiro);
    }

    const aceitas   = COMPATIVEIS[posicaoVaga] || [];
    const distancia = aceitas.indexOf(posicaoJogador);
    const desconto  = (distancia === -1 || PENALIDADES.porDistancia[distancia] === undefined)
        ? PENALIDADES.incompativel
        : PENALIDADES.porDistancia[distancia];

    return Math.max(PENALIDADES.minima, forca - desconto);
}

/* Quanto o jogador perde de over se for escalado naquela vaga (0 = nada) */
function perdaNaVaga(jogador, vaga) {
    return jogador.forca - forcaNaPosicao(jogador.forca, jogador.posicao, vaga.pos, jogador.posicoesSecundarias);
}

/* ------------------------------------------------------------------
   1) DESENHA O CAMPO
   ------------------------------------------------------------------ */
/* Cor do time para usar em TEXTO e detalhes sobre o fundo escuro da tela:
   se for escura demais para ler (ex.: azul-marinho), vai clareando aos
   poucos, misturando com branco, ate o contraste ficar bom. */
function corLegivel(corTime) {
    let rgb = rgbDe(corTime);
    if (!rgb) { return '#e0b354'; }

    const LUMINANCIA_DO_FUNDO = 0.009;       // o cinza quase preto das caixas (#161815)
    for (let passo = 0; passo < 15; passo++) {
        if ((luminanciaDe(rgb) + 0.05) / (LUMINANCIA_DO_FUNDO + 0.05) >= 3.0) { break; }
        rgb = rgb.map(function (c) { return Math.round(c + (255 - c) * 0.12); });
    }
    return '#' + rgb.map(function (c) { return c.toString(16).padStart(2, '0'); }).join('');
}

// Os detalhes da tela (barrinhas dos titulos, numeros dos titulares) usam a cor do time
const raizEscalacao = document.querySelector('.colunas-escalacao');
if (raizEscalacao) {
    raizEscalacao.style.setProperty('--destaque', corLegivel(COR_TIME));
    // o botao de confirmar usa a cor exata do time, com o texto na cor que contrasta
    raizEscalacao.style.setProperty('--cor-time', COR_TIME);
    raizEscalacao.style.setProperty('--cor-time-texto', corDoNumero(COR_TIME));
    // o painel lateral fica fora dessa area, entao recebe as mesmas cores
    const painelLateral = document.getElementById('painel-jogadores');
    if (painelLateral) {
        painelLateral.style.setProperty('--cor-time', COR_TIME);
        painelLateral.style.setProperty('--cor-time-texto', corDoNumero(COR_TIME));
    }
}

function desenharCampo() {
    let html = '<div class="campo">'
             + '<div class="area-gol baixo"></div>'
             + '<div class="area-gol cima"></div>';

    VAGAS.forEach(function (vaga, indice) {
        const jogador = acharJogador(escalacao[indice]);
        const vazia   = (jogador === null);

        // Na camisa vai o over JA descontado, se ele estiver fora de posicao
        const perda = vazia ? 0 : perdaNaVaga(jogador, vaga);
        const forcaNaVaga = vazia ? 0 : (jogador.forca - perda);

        html += '<button type="button" class="jogador-campo' + (vazia ? ' vazio' : '')
              + (perda > 0 ? ' fora-posicao' : '') + '"'
              + ' style="left:' + vaga.x + '%; top:' + vaga.y + '%"'
              + (perda > 0 ? ' title="' + jogador.posicao + ' jogando de ' + vaga.pos
                             + ': -' + perda + ' de over"' : '')
              + ' data-vaga="' + indice + '">'
              + '<span class="camisa"' + (vazia ? '' : ' style="background:' + esc(COR_TIME) + ';color:' + corDoNumero(COR_TIME) + '"') + '>'
              + (vazia ? '+' : forcaNaVaga)
              + '</span>'
              + '<span class="rotulo">' + (vazia ? 'Escolher' : esc(nomeCurto(jogador.nome))) + '</span>'
              + '<span class="rotulo rotulo-pos">' + vaga.pos + '</span>'
              + '</button>';
    });

    html += '</div>';
    areaCampo.innerHTML = html;

    // liga o clique de cada posicao
    areaCampo.querySelectorAll('.jogador-campo').forEach(function (botao) {
        botao.addEventListener('click', function () {
            abrirPainel(Number(botao.dataset.vaga));
        });
    });
}

/* ------------------------------------------------------------------
   2) LISTA DE TITULARES E CAMPO ESCONDIDO DO FORMULARIO
   ------------------------------------------------------------------ */
function atualizarLista() {
    let html = '';
    let soma = 0;
    let preenchidas = 0;

    VAGAS.forEach(function (vaga, indice) {
        const jogador = acharJogador(escalacao[indice]);

        let celulaForca = '—';

        if (jogador) {
            const perda = perdaNaVaga(jogador, vaga);
            const forcaNaVaga = jogador.forca - perda;

            // A media do time usa a forca ja descontada, igual a simulacao
            soma += forcaNaVaga;
            preenchidas++;

            celulaForca = (perda === 0)
                ? String(forcaNaVaga)
                : '<span class="forca-caiu" title="' + jogador.posicao + ' jogando de '
                  + vaga.pos + '">' + forcaNaVaga
                  + ' <small class="forca-queda">&minus;' + perda + '</small></span>';
        }

        html += '<li>'
              + '<span><span class="lp">' + vaga.pos + '</span>'
              + (jogador ? '<span class="nome-jogador">' + esc(jogador.nome) + '</span>' : '<em style="color:var(--texto-fraco)">vaga livre</em>')
              + '</span>'
              + '<span>' + celulaForca + '</span>'
              + '</li>';
    });

    listaTitulares.innerHTML = html;

    const media = preenchidas > 0 ? Math.round(soma / preenchidas) : 0;
    // O botao de confirmar ja avisa quando faltam titulares; aqui so a forca media
    resumo.innerHTML = preenchidas > 0
        ? 'Força média: <strong style="color:var(--destaque, var(--azul-claro))">' + media + '</strong>'
        : '';

    // O PHP recebe os ids separados por virgula, na ordem das vagas
    campoTitulares.value = escalacao.map(function (id) { return id === null ? 0 : id; }).join(',');

    // So deixa confirmar com os 11 escalados
    const botao = document.getElementById('botao-confirmar');
    botao.disabled = (preenchidas < 11);
    botao.classList.toggle('botao-desativado', preenchidas < 11);
    botao.textContent = (preenchidas < 11)
        ? 'Escale os 11 titulares'
        : (botao.dataset.rotulo || 'Confirmar');
}

/* ------------------------------------------------------------------
   3) PAINEL LATERAL COM OS JOGADORES DISPONIVEIS
   ------------------------------------------------------------------ */
/* O painel tem duas abas: "Reservas" (quem ainda nao esta jogando) e
   "Trocar com titular" (quem ja esta em outra posicao do campo: ao escolher,
   os dois trocam de lugar). */
let abaPainel = 'reservas';

function abrirPainel(indiceVaga) {
    vagaAberta = indiceVaga;
    abaPainel = 'reservas';
    desenharPainel();
    painel.classList.add('aberto');
}

function desenharPainel() {
    const indiceVaga = vagaAberta;
    const vaga = VAGAS[indiceVaga];

    painelTitulo.textContent = 'Posição: ' + vaga.pos;

    // ids ja usados em OUTRAS vagas: nao podem entrar como reserva, mas podem trocar de lugar
    const usados = escalacao.filter(function (id, i) {
        return id !== null && i !== indiceVaga;
    });

    const comPerda = function (j) { return { jogador: j, perda: perdaNaVaga(j, vaga) }; };

    /* Reservas, ordenados: primeiro quem perde menos over jogando nessa vaga
       (posicao natural ou secundaria empatam em 1o lugar, com perda 0), e
       dentro de cada grupo o mais forte primeiro. */
    const reservas = COLECAO
        .filter(function (j) { return usados.indexOf(j.id) === -1; })
        .map(comPerda)
        .sort(function (a, b) {
            if (a.perda !== b.perda) { return a.perda - b.perda; }
            return b.jogador.forca - a.jogador.forca;
        });

    /* Titulares das outras vagas. Para cada um, calcula quanto over se perde na
       troca: o dele aqui + o de quem esta nesta vaga indo para a vaga dele.
       As trocas que menos custam aparecem primeiro. */
    const atual = acharJogador(escalacao[indiceVaga]);
    const titulares = usados
        .map(function (id) { return acharJogador(id); })
        .filter(Boolean)
        .map(function (j) {
            const vagaDele   = VAGAS[escalacao.indexOf(j.id)];
            const perda      = perdaNaVaga(j, vaga);
            const perdaDoAtual = atual ? perdaNaVaga(atual, vagaDele) : 0;
            return { jogador: j, perda: perda, vagaDele: vagaDele, perdaDoAtual: perdaDoAtual };
        })
        .sort(function (a, b) {
            const custoA = a.perda + a.perdaDoAtual;
            const custoB = b.perda + b.perdaDoAtual;
            if (custoA !== custoB) { return custoA - custoB; }
            return b.jogador.forca - a.jogador.forca;
        });

    if (titulares.length === 0) { abaPainel = 'reservas'; }

    painelSub.textContent = (abaPainel === 'reservas')
        ? (reservas.length === 1 ? '1 jogador disponível. ' : reservas.length + ' jogadores disponíveis. ')
          + 'O número é o over que cada um teria nesta vaga: fora de posição, o jogador rende menos.'
        : 'Escolha um titular para trocar de lugar com quem está aqui. '
          + 'O número é o over que ele teria nesta vaga; as trocas que menos custam vêm primeiro.';

    let html = '';

    // Abas (so aparecem se ja houver outros titulares)
    if (titulares.length > 0) {
        html += '<div class="abas-painel">'
              + '<button type="button" class="filtro' + (abaPainel === 'reservas' ? ' ativo' : '')
              + '" data-aba="reservas">Reservas (' + reservas.length + ')</button>'
              + '<button type="button" class="filtro' + (abaPainel === 'titulares' ? ' ativo' : '')
              + '" data-aba="titulares">Trocar com titular (' + titulares.length + ')</button>'
              + '</div>';
    }

    if (abaPainel === 'reservas') {

        // Botao para esvaziar a vaga
        if (escalacao[indiceVaga] !== null) {
            html += '<button type="button" class="opcao-jogador" data-id="0">'
                  + '<span class="of">&times;</span>'
                  + '<span><strong>Tirar do time</strong><br>'
                  + '<span class="op">deixa a vaga livre</span></span>'
                  + '</button>';
        }

        reservas.forEach(function (item) {
            const j = item.jogador;
            const escolhido = (escalacao[indiceVaga] === j.id);

            // Quanto ele valeria NESTA vaga
            const perda = item.perda;
            const forcaNaVaga = j.forca - perda;

            html += '<button type="button" class="opcao-jogador ' + classeRaridade(j.raridade)
                  + (escolhido ? ' escolhido' : '') + (perda > 0 ? ' fora-posicao' : '')
                  + '" data-id="' + j.id + '">'
                  + '<span class="of">' + forcaNaVaga + '</span>'
                  + '<span><strong class="nome-jogador">' + esc(j.nome) + '</strong><br>'
                  + '<span class="op">' + j.posicao
                  + ((j.posicoesSecundarias && j.posicoesSecundarias.length)
                        ? ' (também ' + j.posicoesSecundarias.join(', ') + ')'
                        : '')
                  + ', ' + rotuloRaridade(j.raridade) + ', ' + esc(j.clube)
                  + (perda > 0
                        ? '<br><span class="op-queda">fora de posição: '
                          + j.forca + ' &rarr; ' + forcaNaVaga + ' (&minus;' + perda + ')</span>'
                        : '')
                  + '</span></span>'
                  + '</button>';
        });

        if (reservas.length === 0) {
            html += '<p class="subtitulo">Nenhum reserva disponível.</p>';
        }

    } else {

        // "atual" = quem esta nesta vaga agora (vai para a vaga do titular escolhido)
        titulares.forEach(function (item) {
            const j = item.jogador;
            const perda = item.perda;
            const forcaNaVaga = j.forca - perda;
            const vagaDele = item.vagaDele;
            const perdaDoAtual = item.perdaDoAtual;

            html += '<button type="button" class="opcao-jogador ' + classeRaridade(j.raridade)
                  + ((perda > 0 || perdaDoAtual > 0) ? ' fora-posicao' : '')
                  + '" data-id="' + j.id + '" data-troca="1">'
                  + '<span class="of">' + forcaNaVaga + '</span>'
                  + '<span><strong class="nome-jogador">' + esc(j.nome) + '</strong><br>'
                  + '<span class="op">' + j.posicao + ', hoje joga de ' + vagaDele.pos + '</span>'
                  + (perda > 0
                        ? '<br><span class="op-queda">aqui fica fora de posição: '
                          + j.forca + ' &rarr; ' + forcaNaVaga + ' (&minus;' + perda + ')</span>'
                        : '')
                  + (atual
                        ? '<br><span class="op">' + esc(nomeCurto(atual.nome)) + ' iria jogar de ' + vagaDele.pos
                          + (perdaDoAtual > 0
                                ? ' <span class="op-queda">(&minus;' + perdaDoAtual + ' de over)</span>'
                                : '')
                          + '</span>'
                        : '<br><span class="op">a vaga dele ficaria livre</span>')
                  + '</span></span>'
                  + '</button>';
        });
    }

    painelLista.innerHTML = html;

    // troca de aba
    painelLista.querySelectorAll('.abas-painel .filtro').forEach(function (botao) {
        botao.addEventListener('click', function () {
            abaPainel = botao.dataset.aba;
            desenharPainel();
        });
    });

    // escolha de um jogador
    painelLista.querySelectorAll('.opcao-jogador').forEach(function (botao) {
        botao.addEventListener('click', function () {
            const id = Number(botao.dataset.id);

            if (botao.dataset.troca === '1') {
                // troca de lugar: o titular escolhido vem para ca e quem estava aqui vai para a vaga dele
                const origem = escalacao.indexOf(id);
                const quemEstavaAqui = escalacao[vagaAberta];
                escalacao[vagaAberta] = id;
                escalacao[origem] = quemEstavaAqui;
            } else {
                escalacao[vagaAberta] = (id === 0) ? null : id;
            }

            fecharPainel();
            desenharCampo();
            atualizarLista();
        });
    });
}

function fecharPainel() {
    painel.classList.remove('aberto');
    vagaAberta = null;
}

function classeRaridade(raridade) {
    return 'r-' + String(raridade).toLowerCase();
}

/* Nome da raridade para MOSTRAR, com acento (o valor interno nao tem acento) */
function rotuloRaridade(raridade) {
    return { Lendario: 'Lendário', Epico: 'Épico' }[raridade] || raridade;
}

// Fecha o painel pelo "x" ou pela tecla Esc
document.getElementById('fechar-painel').addEventListener('click', fecharPainel);
document.addEventListener('keydown', function (evento) {
    if (evento.key === 'Escape') { fecharPainel(); }
});

/* ------------------------------------------------------------------
   4) ESTILO DE JOGO
   Trocar o estilo NAO recarrega a tela: recarregar desfazia as trocas
   ainda nao confirmadas no campo. Aqui so mudam a explicacao do estilo e
   o valor que os formularios (Confirmar / Escalar automaticamente) enviam.
   ------------------------------------------------------------------ */
const seletorEstilo = document.getElementById('estilo');
const textoEstilo   = document.getElementById('texto-estilo');

if (seletorEstilo) {
    seletorEstilo.addEventListener('change', function () {
        const estilo = seletorEstilo.value;

        document.querySelectorAll('input[type="hidden"][name="estilo"]').forEach(function (campo) {
            campo.value = estilo;
        });
        if (textoEstilo) {
            textoEstilo.innerHTML = '<strong>' + esc(estilo) + ':</strong> ' + esc(ESTILOS_TEXTO[estilo] || '');
        }
    });
}

/* ------------------------------------------------------------------
   Desenha tudo pela primeira vez
   ------------------------------------------------------------------ */
desenharCampo();
atualizarLista();
