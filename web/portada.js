// La pantalla de carga: un dibujo de la isla, cuanto falta y un consejo. La quita el motor al arrancar (borra #status) y aqui se funde con el juego.
// Tambien, la pantalla completa: el boton solo sale mientras carga (jugando tapaba el mapa); lo que se elija se recuerda y la proxima vez entra sola con el primer toque.
// El dibujo se rehace con web/haz_portada.sh. Con ?sinportada=1, como viene de Godot.
(() => {
	const d = document, r = d.documentElement, app = matchMedia('(display-mode: fullscreen), (display-mode: standalone)').matches
	const guarda = v => { try { if (v === undefined) return localStorage.getItem('punk_pc'); localStorage.setItem('punk_pc', v) } catch (e) { return null } }
	const CONSEJOS = [
		'El color del bocadillo nunca miente. La palabra, a veces.',
		'Mantén Auto y pelea solo. En cuanto tocas el joystick, mandas tú.',
		'Toca el mapa redondo para ver la isla entera.',
		'Casi todo lo que ves se puede romper.',
		'Cada cofre guarda un punto de talento.',
		'Si te tumban, despiertas en el muelle con todo lo que llevabas.',
		'Enciende el faro y la carta te dirá en qué islas quedan cofres.',
		'Los piratas van a lo suyo: si no les das, no te dan.',
		'Un rival más fuerte que tú da más experiencia.',
		'Reiniciar los talentos es gratis: prueba otra rama.',
		'En la carta, arrastra con un dedo y acerca con dos.',
		'Junta a los enemigos y un solo golpe les dará a todos.',
		'Creces en lo que haces: quien más pega, más fuerza gana.',
		'En los tablones hay encargos. Se cobran solos.',
		'Rebobina, de la fruta Péndulo, te devuelve la vida que tenías hace tres segundos.',
	]
	const VERSION = '@VERSION@'      // la pone exporta_web.sh; sin ella no se dice nada
	const e = d.createElement('style')
	e.textContent = `
#status{background:#2f9bea!important;overflow:hidden}
#status-splash,#status-progress{display:none!important}
#status-notice{z-index:3}
#portada{position:fixed;inset:0;z-index:2;color:#f5f2e8;font:600 16px/1.35 system-ui,sans-serif;background:#2f9bea}
#portada img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:42% 60%}
#portada .pie{position:absolute;left:0;right:0;bottom:0;padding:90px 24px calc(26px + env(safe-area-inset-bottom));text-align:center;background:linear-gradient(transparent,rgba(15,13,15,.78) 58%)}
#portada p{margin:0 auto;max-width:30em;text-shadow:0 1px 3px rgba(15,13,15,.7)}
#portada .consejo{min-height:2.7em;display:flex;align-items:center;justify-content:center;transition:opacity .35s}
#portada .barra{height:12px;max-width:420px;margin:12px auto 8px;border:3px solid #0f0d0f;border-radius:10px;background:rgba(245,242,232,.28);overflow:hidden}
#portada .barra i{display:block;height:100%;width:100%;background:#c2d65c;transform:scaleX(0);transform-origin:0 50%;transition:transform .25s linear}
#portada .barra.abre i{transform:none;width:35%;border-radius:8px;animation:va 1.1s ease-in-out infinite alternate}
@keyframes va{from{transform:translateX(0)}to{transform:translateX(186%)}}
#portada .va{font-size:14px;opacity:.9}
#portada .ver{font-size:12px;opacity:.62;margin-top:4px}
#portada button{position:absolute;top:calc(12px + env(safe-area-inset-top));right:calc(12px + env(safe-area-inset-right));height:44px;padding:0 14px 0 10px;display:flex;align-items:center;gap:8px;border:3px solid #0f0d0f;border-radius:14px;background:#2a252e;color:inherit;font:inherit;font-size:14px;touch-action:manipulation}
#portada svg{width:22px;height:22px;stroke:currentColor;stroke-width:2.6;fill:none}
@media (orientation:landscape){#portada .pie{padding:56px 28px calc(20px + env(safe-area-inset-bottom)) calc(28px + env(safe-area-inset-left));text-align:left;background:linear-gradient(transparent,rgba(15,13,15,.72) 70%)}#portada .pie *{margin-left:0}#portada .consejo{justify-content:flex-start}}`
	const entra = () => r.requestFullscreen({ navigationUI: 'hide' }).then(() => guarda('1'), () => {})
	addEventListener('DOMContentLoaded', () => {
		const s = d.getElementById('status'), va = d.getElementById('status-progress')
		if (!s || !va || /[?&]sinportada=1/.test(location.search)) return
		d.head.appendChild(e)
		const x = d.createElement('div')
		x.id = 'portada'
		x.innerHTML = '<picture><source media="(orientation: portrait)" srcset="portada_v.webp"><img src="portada_h.webp" alt="" fetchpriority="high" decoding="sync"></picture>' +
			'<div class="pie"><p class="consejo"></p><div class="barra"><i></i></div><p class="va">Bajando el juego</p>' + (VERSION.includes('@') ? '' : `<p class="ver">${VERSION}</p>`) + '</div>'
		const [dice, barra, cuanto] = ['.consejo', '.barra', '.va'].map(q => x.querySelector(q))
		if (r.requestFullscreen && !app) {
			const b = d.createElement('button')
			b.innerHTML = '<svg viewBox="0 0 24 24"><path d="M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5"/></svg>Pantalla completa'
			b.addEventListener('click', entra)
			x.appendChild(b)
			d.addEventListener('fullscreenchange', () => { b.style.display = d.fullscreenElement ? 'none' : 'flex'; if (!d.fullscreenElement) guarda('0') })
			// el navegador solo deja entrar con un toque: el primero que haya
			addEventListener('pointerup', () => { if (guarda() === '1' && !d.fullscreenElement) entra() }, { capture: true, once: true })
		}
		let k = Math.floor(Math.random() * CONSEJOS.length)
		dice.textContent = CONSEJOS[k]
		const otro = setInterval(() => { dice.style.opacity = 0; setTimeout(() => { k = (k + 1) % CONSEJOS.length; dice.textContent = CONSEJOS[k]; dice.style.opacity = 1 }, 350) }, 5200)
		const lee = setInterval(() => {
			const u = va.max > 1 ? va.value / va.max : 0
			if (u >= 0.995) { barra.classList.add('abre'); cuanto.textContent = 'Abriendo'; clearInterval(lee); return }
			barra.firstChild.style.transform = `scaleX(${u})`
			if (u > 0) cuanto.textContent = `Bajando el juego: ${Math.floor(u * 100)} %`
		}, 200)
		s.appendChild(x)
		// al arrancar, el motor borra #status: el dibujo se queda hasta que el juego se ha pintado un par de veces y se funde
		new MutationObserver((_, ojo) => {
			if (d.getElementById('status')) return
			ojo.disconnect(); clearInterval(otro); clearInterval(lee)
			x.style.pointerEvents = 'none'
			d.body.appendChild(x)
			let n = 0
			const paso = () => { if (++n < 4) return requestAnimationFrame(paso); x.style.transition = 'opacity .5s'; x.style.opacity = 0; setTimeout(() => x.remove(), 600) }
			requestAnimationFrame(paso)
		}).observe(d.body, { childList: true })
	})
})()
