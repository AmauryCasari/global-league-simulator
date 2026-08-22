/* =====================================================================
   ESCOLHA DE TIME / ADVERSARIO (Figuras 17 e 18)
   O que este arquivo faz:
   1) filtra a lista de times conforme o pais escolhido;
   2) mostra escudo, nome, pais e o elenco do time selecionado.
   As variaveis TIMES e ELENCOS vem do PHP (json_encode) na propria pagina.
   ===================================================================== */

// Pega os elementos da tela
const selectPais  = document.getElementById('pais');
const selectTime  = document.getElementById('id_time_real');
const painelTime  = document.getElementById('painel-time');

// Guarda uma copia de todas as <option> de time, para poder refiltrar
const todasOpcoes = Array.from(selectTime.options).map(function (op) {
    return { valor: op.value, texto: op.text, pais: op.dataset.pais };
});

/* Refaz a lista de times mostrando so os do pais escolhido */
function filtrarPorPais() {
    const paisEscolhido = selectPais.value;

    selectTime.innerHTML = '';   // limpa a lista atual

    todasOpcoes.forEach(function (item) {
        // "" significa "todos os paises"
        if (paisEscolhido === '' || item.pais === paisEscolhido) {
            const opcao = document.createElement('option');
            opcao.value = item.valor;
            opcao.text = item.texto;
            opcao.dataset.pais = item.pais;
            selectTime.appendChild(opcao);
        }
    });

    mostrarTime();
}

/* Cor da borda da carta conforme a raridade */
function classeRaridade(raridade) {
    return 'r-' + String(raridade).toLowerCase();
}

/* Caminho do escudo: arquivo local ("milan.svg") ou URL completa da
   internet ("https://..."), igual a funcao caminhoEscudo() do PHP. */
function caminhoEscudo(valor) {
    valor = String(valor || '').trim();
    if (valor === '') { return 'img/escudo_padrao.svg'; }
    if (valor.indexOf('http://') === 0 || valor.indexOf('https://') === 0) { return valor; }
    return 'img/' + valor;
}

/* Desenha o painel com escudo, nome, pais e elenco do time selecionado */
function mostrarTime() {
    const id = selectTime.value;

    if (!id) {
        painelTime.innerHTML = '<p class="subtitulo">Nenhum time selecionado.</p>';
        return;
    }

    // Procura o time pelo id
    const time = TIMES.find(function (t) { return String(t.id_time_real) === String(id); });
    if (!time) { return; }

    const elenco = ELENCOS[id] || [];

    // Cabecalho do painel: escudo + nome + pais + forca
    let html = '<div style="display:flex;align-items:center;gap:16px;margin-bottom:16px">'
             + '<img src="' + caminhoEscudo(time.escudo) + '" alt="Escudo" referrerpolicy="no-referrer" style="width:64px;height:64px;object-fit:contain"'
             + ' onerror="this.style.display=\'none\'">'
             + '<div>'
             + '<div style="font-size:22px;font-weight:800">' + time.nome_time + '</div>'
             + '<div style="color:var(--texto-fraco);font-size:13px">' + time.pais_origem + '</div>'
             + '<div style="color:var(--azul-claro);font-size:13px;font-weight:700">Força do elenco: '
             + time.nivel_forca + '</div>'
             + '</div></div>';

    // Elenco em formato de cartas
    html += '<h3>Elenco (' + elenco.length + ' jogadores)</h3><div class="grade-cartas">';

    elenco.forEach(function (j) {
        html += '<div class="carta ' + classeRaridade(j.raridade) + '">'
              + '<span class="selo">' + j.raridade + '</span>'
              + '<div class="forca">' + j.forca + '</div>'
              + '<div class="nome">' + j.nome + '</div>'
              + '<div class="pos">' + j.posicao + '</div>'
              + '</div>';
    });

    html += '</div>';
    painelTime.innerHTML = html;
}

// Liga os eventos e desenha a tela pela primeira vez
selectPais.addEventListener('change', filtrarPorPais);
selectTime.addEventListener('change', mostrarTime);
mostrarTime();
