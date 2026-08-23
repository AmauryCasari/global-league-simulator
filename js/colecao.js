/* =====================================================================
   FILTRO DA COLECAO POR POSICAO (Figura 22 / RF8)
   Nao recarrega a pagina: apenas esconde as cartas que nao sao da
   posicao escolhida.
   ===================================================================== */

const botoesFiltro = document.querySelectorAll('#filtros-posicao .filtro');
const cartasColecao = document.querySelectorAll('#grade-colecao .carta');

/* Aplica o filtro escolhido */
function aplicarFiltro(posicao) {
    cartasColecao.forEach(function (carta) {
        const combina = (posicao === 'todas' || carta.dataset.posicao === posicao);
        carta.style.display = combina ? '' : 'none';
    });
}

// Liga o clique de cada botao de filtro
botoesFiltro.forEach(function (botao) {
    botao.addEventListener('click', function () {
        // marca so o botao clicado como ativo
        botoesFiltro.forEach(function (b) { b.classList.remove('ativo'); });
        botao.classList.add('ativo');

        aplicarFiltro(botao.dataset.posicao);
    });
});

// Comeca mostrando todas
aplicarFiltro('todas');
