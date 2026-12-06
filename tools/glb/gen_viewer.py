import json, re

boxes = json.load(open('box_parts.json'))

INFO = {
 'suhu_belakang': ('Sensor suhu Belakang', 'DS18B20 tahan air, menempel di dinding belakang dekat pendingin.'),
 'suhu_kiri':     ('Sensor suhu Kiri',     'DS18B20 tahan air, menempel di dinding kiri.'),
 'suhu_kanan':    ('Sensor suhu Kanan',    'DS18B20 tahan air, menempel di dinding kanan.'),
 'suhu_depan':    ('Sensor suhu Depan',    'DS18B20 tahan air, menempel di dinding depan.'),
 'gas':           ('Sensor gas MQ-135',    'Mendeteksi gas hasil pembusukan di dalam box (mis. amonia, CO2).'),
 'loadcell':      ('Sensor berat',         'Load cell di dasar box, mengukur berat isi lewat alas penimbang.'),
 'alas':          ('Alas penimbang',       'Menopang makanan dan meneruskan beratnya ke load cell.'),
 'pcb_sensor':    ('PCB sensor',           'Kotak hitam di dalam box, tempat semua kabel sensor tersambung.'),
 'pcb_pendingin': ('PCB pendingin',        'Kotak hitam di luar box, mengatur Peltier dan kipas.'),
 'hs_dalam':      ('Heatsink dalam',       'Sisi dingin pendingin, menyerap panas dari dalam box. Peltier ada di antara heatsink dalam dan luar, di dalam dinding.'),
 'hs_luar':       ('Heatsink luar',        'Sisi panas pendingin, panasnya dibuang oleh kipas.'),
 'kipas':         ('Kipas',                'Meniup udara lewat heatsink luar agar panasnya terbuang.'),
 'kabel_suhu':    ('Kabel sensor suhu',    'Menghubungkan probe suhu ke PCB sensor.'),
 'kabel_gas':     ('Kabel sensor gas',     'Menghubungkan modul MQ-135 ke PCB sensor.'),
 'kabel_berat':   ('Kabel load cell',      'Empat kabel (merah, hitam, hijau, putih) ke PCB sensor.'),
 'kabel_kipas':   ('Kabel kipas',          'Menghubungkan PCB pendingin ke kipas.'),
 'styro':         ('Box styrofoam',        'Menahan suhu di dalam box tetap stabil.'),
}

def key(name):
    m = re.match(r'(?:kabel_)?probe_(belakang|kiri|kanan|depan)', name)
    if m and not name.startswith('kabel'): return 'suhu_' + m.group(1)
    if name.startswith('kabel_probe'): return 'kabel_suhu'
    if name.startswith('kabel_mq135'): return 'kabel_gas'
    if name.startswith('loadcell_kabel'): return 'kabel_berat'
    if name.startswith('kabel_pcb_pendingin'): return 'kabel_kipas'
    if name.startswith('mq135'): return 'gas'
    if name.startswith('loadcell'): return 'loadcell'
    if name.startswith('alas'): return 'alas'
    if name.startswith('pcb_sensor'): return 'pcb_sensor'
    if name.startswith('pcb_pendingin'): return 'pcb_pendingin'
    if name.startswith('heatsink_dalam'): return 'hs_dalam'
    if name.startswith('heatsink_luar'): return 'hs_luar'
    if name.startswith('kipas'): return 'kipas'
    if name.startswith('dinding') or name.startswith('box_dasar'): return 'styro'
    raise ValueError(name)

parts = [[key(b[0])] + b[1:] for b in boxes]
used = sorted({p[0] for p in parts})
info = {k: list(INFO[k]) for k in used}

DATA = 'var BOX_PARTS=' + json.dumps(parts, separators=(',', ':'), ensure_ascii=False) + ';\n' + \
       'var BOX_INFO=' + json.dumps(info, separators=(',', ':'), ensure_ascii=False) + ';\n'

CSS = """
<style>
html,body{overflow:hidden!important}
#bx-wrap{width:0;height:0;position:relative;pointer-events:none}
#bx-card{display:none;position:absolute;left:0;bottom:14px;transform:translateX(-50%);
  width:210px;background:#fff;border-radius:14px;padding:9px 13px 10px;
  box-shadow:0 4px 16px rgba(0,0,0,.3);font-family:sans-serif;color:#171C1F}
#bx-card.on{display:block}
#bx-card.below{bottom:auto;top:14px}
#bx-card.below:after{bottom:auto;top:-6px}
#bx-card b{display:block;font-size:13px;font-weight:700}
#bx-card span{display:block;font-size:11.5px;line-height:1.35;color:#40484C;margin-top:3px}
#bx-card:after{content:"";position:absolute;left:calc(50% - var(--sh,0px));bottom:-6px;width:12px;height:12px;background:#fff;
  transform:translateX(-50%) rotate(45deg);box-shadow:3px 3px 6px rgba(0,0,0,.12)}
</style>
"""
BODY = '<div slot="hotspot-info" id="bx-wrap"><div id="bx-card"><b id="bx-t"></b><span id="bx-d"></span></div></div>\n'

JS = DATA + r"""
(function () {
  var mv = document.currentScript.parentElement;
  // Ketukan hanya untuk memilih komponen: matikan geser-pusat-kamera saat ketuk,
  // geser dua jari, dan animasi petunjuk, supaya tampilan tidak berpindah-pindah.
  mv.setAttribute('disable-tap', '');
  mv.setAttribute('disable-pan', '');
  mv.setAttribute('interaction-prompt', 'none');
  // Cegah fokus menggulir halaman induk (Flutter Web membungkus ini dalam iframe).
  var _focus = HTMLElement.prototype.focus;
  HTMLElement.prototype.focus = function (o) { o = o || {}; o.preventScroll = true; return _focus.call(this, o); };
  // Elemen internal model-viewer (.userInput) bisa difokus; di Flutter Web itu memicu
  // peringatan aria-hidden dan menggulir halaman. Jadikan tidak bisa difokus.
  function noFocus() {
    try {
      var u = mv.shadowRoot && mv.shadowRoot.querySelectorAll('.userInput, canvas, [tabindex]');
      for (var i = 0; u && i < u.length; i++) {
        u[i].removeAttribute('tabindex'); u[i].style.outline = 'none';
        u[i].setAttribute('tabindex', '-1'); u[i].removeAttribute('tabindex');
      }
    } catch (_) {}
  }
  noFocus(); mv.addEventListener('load', noFocus); setTimeout(noFocus, 500);
  mv.addEventListener('focusin', function (e) { try { e.target.blur(); document.activeElement.blur(); } catch (_) {} }, true);
  mv.addEventListener('mousedown', function (e) { e.preventDefault(); });
  var card = document.getElementById('bx-card');
  var down = null, cam = null;

  function hide() { card.classList.remove('on'); }

  function pick(x, y, z) {
    var near = [], best = null, bd = 1e9, i, p, dx, dy, dz, d, vol;
    for (i = 0; i < BOX_PARTS.length; i++) {
      p = BOX_PARTS[i];
      dx = Math.max(p[1] - x, 0, x - p[4]);
      dy = Math.max(p[2] - y, 0, y - p[5]);
      dz = Math.max(p[3] - z, 0, z - p[6]);
      d = Math.sqrt(dx * dx + dy * dy + dz * dz);
      vol = (p[4] - p[1] + .004) * (p[5] - p[2] + .004) * (p[6] - p[3] + .004);
      if (d <= 0.004) near.push([vol, p[0]]);
      if (d < bd) { bd = d; best = p[0]; }
    }
    if (near.length) { near.sort(function (a, b) { return a[0] - b[0]; }); return near[0][1]; }
    return bd <= 0.01 ? best : null;
  }

  function snap() {
    var o = mv.getCameraOrbit(), t = mv.getCameraTarget();
    return {orbit: o.theta + 'rad ' + o.phi + 'rad ' + o.radius + 'm',
            target: t.x + 'm ' + t.y + 'm ' + t.z + 'm'};
  }

  function fit() {                                   // jepit kartu agar tidak keluar area
    var r, vw = window.innerWidth, sh = 0;
    card.style.left = '0px'; card.classList.remove('below');
    r = card.getBoundingClientRect();
    if (r.top < 4) { card.classList.add('below'); r = card.getBoundingClientRect(); }
    if (r.left < 4) sh = 4 - r.left; else if (r.right > vw - 4) sh = vw - 4 - r.right;
    card.style.left = sh + 'px';
    card.style.setProperty('--sh', sh + 'px');
  }

  mv.addEventListener('pointerdown', function (e) {
    down = [e.clientX, e.clientY];
    try { cam = snap(); } catch (_) { cam = null; }
  });
  mv.addEventListener('pointerup', function (e) {
    if (!down) return;
    var dx = e.clientX - down[0], dy = e.clientY - down[1];
    down = null;
    if (dx * dx + dy * dy > 64) return;            // digeser = memutar kamera, bukan ketukan
    if (cam) {                                     // ketukan tidak boleh menggeser kamera sedikit pun
      mv.cameraOrbit = cam.orbit; mv.cameraTarget = cam.target; mv.jumpCameraToGoal();
    }
    var hit = null;
    try { hit = mv.positionAndNormalFromPoint(e.clientX, e.clientY); } catch (_) {}
    if (!hit) { hide(); return; }
    var k = pick(hit.position.x, hit.position.y, hit.position.z);
    if (!k) { hide(); return; }
    document.getElementById('bx-t').textContent = BOX_INFO[k][0];
    document.getElementById('bx-d').textContent = BOX_INFO[k][1];
    mv.updateHotspot({name: 'hotspot-info',
      position: hit.position.x + ' ' + hit.position.y + ' ' + hit.position.z});
    card.classList.add('on');
    setTimeout(fit, 80);
  });
})();
"""

HTML = CSS + BODY + '<script>' + JS + '</script>\n'
assert "'''" not in HTML
open('viewer_inner.html', 'w').write(HTML)

dart = """// DIHASILKAN OTOMATIS oleh tools/glb/gen_viewer.py - jangan diedit manual.
//
// Isi di dalam <model-viewer>: kartu info komponen + skrip deteksi ketukan.
// Ketukan pada model diubah menjadi titik 3D, lalu dicocokkan ke komponen
// terdekat berdasarkan kotak batas tiap bagian (BOX_PARTS).
const String kBoxViewerHtml = r'''""" + HTML + """''';
"""
open('box_viewer_html.dart', 'w').write(dart)
print(len(HTML), 'byte,', len(parts), 'kotak,', len(used), 'komponen')
