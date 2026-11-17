/* =====================================================================
   ANIMACAO DE ABERTURA DE PACOTE
   As cartas comecam "viradas" (escondidas). Ao clicar, cada uma vira e
   mostra o jogador. O botao "Revelar todas" vira uma por uma.
   ===================================================================== */

// Estilo das cartas escondidas, criado aqui para nao poluir o CSS geral
const estilo = document.createElement('style');
estilo.textContent =
    '.carta-virada > *          { visibility: hidden; }' +
    '.carta-virada              { cursor: pointer; background: var(--fundo-caixa2);' +
    '                             border-color: var(--azul) !important;   position: relative; }' +
    '.carta-virada::after       { content: "?"; visibility: visible; position: absolute;' +
    '                             inset: 0; display: flex; align-items: center;' +
    '                             justify-content: center; font-size: 40px;' +
    '                             font-family: var(--fonte-titulo);' +
    '                             font-weight: 700; color: var(--azul); }' +
    '.carta                     { transition: transform .25s ease; }' +
    '.carta-revelando           { transform: scale(1.08); }';
document.head.appendChild(estilo);

const cartas = Array.from(document.querySelectorAll('#cartas-pacote .carta'));

/* Vira uma carta (mostra o jogador) */
function revelar(carta) {
    if (!carta.classList.contains('carta-virada')) {
        return;   // ja estava revelada
    }
    carta.classList.remove('carta-virada');
    carta.classList.add('carta-revelando');

    // tira o "zoom" depois de um instante
    setTimeout(function () {
        carta.classList.remove('carta-revelando');
    }, 250);

    if (!document.querySelector('#cartas-pacote .carta-virada')) {
        terminouDeRevelar();
    }
}

/* Ultima carta revelada: avisa o servidor (o pacote sai da sessao e o usuario
   pode ir para outras telas) e troca o "Revelar todas" pelos botoes de sair. */
let avisouServidor = false;
function terminouDeRevelar() {
    if (avisouServidor) { return; }
    avisouServidor = true;

    const formulario = document.getElementById('form-revelado');
    fetch(formulario.action, { method: 'POST', body: new FormData(formulario), credentials: 'same-origin' })
        .finally(function () {
            document.getElementById('botoes-revelar').hidden = true;
            document.getElementById('aviso-revelar').hidden = true;
            document.getElementById('botoes-sair').hidden = false;
        });
}

// Clique em cada carta
cartas.forEach(function (carta) {
    carta.addEventListener('click', function () {
        revelar(carta);
    });
});

// Botao "Revelar todas": vira uma carta a cada 300 milissegundos
const botaoTudo = document.getElementById('revelar-tudo');
if (botaoTudo) {
    botaoTudo.addEventListener('click', function () {
        cartas.forEach(function (carta, indice) {
            setTimeout(function () {
                revelar(carta);
            }, indice * 300);
        });
    });
}
