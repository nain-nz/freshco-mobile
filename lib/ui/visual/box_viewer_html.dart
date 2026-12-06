// DIHASILKAN OTOMATIS oleh tools/glb/gen_viewer.py - jangan diedit manual.
//
// Isi di dalam <model-viewer>: kartu info komponen + skrip deteksi ketukan.
// Ketukan pada model diubah menjadi titik 3D, lalu dicocokkan ke komponen
// terdekat berdasarkan kotak batas tiap bagian (BOX_PARTS).
const String kBoxViewerHtml = r'''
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
<div slot="hotspot-info" id="bx-wrap"><div id="bx-card"><b id="bx-t"></b><span id="bx-d"></span></div></div>
<script>var BOX_PARTS=[["styro",-0.13,-0.014,-0.13,0.13,0.0,0.13],["styro",-0.13,0.0,-0.13,-0.114,0.17,0.13],["styro",0.114,0.0,-0.13,0.13,0.17,0.13],["styro",-0.114,0.0,-0.13,0.114,0.17,-0.114],["styro",-0.114,0.0,0.114,0.114,0.17,0.13],["hs_dalam",-0.028,0.044,-0.114,0.028,0.1,-0.108],["hs_dalam",-0.026,0.044,-0.108,-0.0225,0.1,-0.084],["hs_dalam",-0.018,0.044,-0.108,-0.0145,0.1,-0.084],["hs_dalam",-0.01,0.044,-0.108,-0.0065,0.1,-0.084],["hs_dalam",-0.002,0.044,-0.108,0.0015,0.1,-0.084],["hs_dalam",0.006,0.044,-0.108,0.0095,0.1,-0.084],["hs_dalam",0.014,0.044,-0.108,0.0175,0.1,-0.084],["hs_dalam",0.022,0.044,-0.108,0.0255,0.1,-0.084],["hs_luar",-0.03,0.044,-0.134,0.03,0.1,-0.13],["hs_luar",-0.028,0.046,-0.16,-0.0245,0.098,-0.134],["hs_luar",-0.0206,0.046,-0.16,-0.0171,0.098,-0.134],["hs_luar",-0.0132,0.046,-0.16,-0.0097,0.098,-0.134],["hs_luar",-0.0058,0.046,-0.16,-0.0023,0.098,-0.134],["hs_luar",0.0016,0.046,-0.16,0.0051,0.098,-0.134],["hs_luar",0.009,0.046,-0.16,0.0125,0.098,-0.134],["hs_luar",0.0164,0.046,-0.16,0.0199,0.098,-0.134],["hs_luar",0.0238,0.046,-0.16,0.0273,0.098,-0.134],["kipas",-0.026,0.046,-0.18,-0.021,0.098,-0.16],["kipas",0.021,0.046,-0.18,0.026,0.098,-0.16],["kipas",-0.021,0.093,-0.18,0.021,0.098,-0.16],["kipas",-0.021,0.046,-0.18,0.021,0.051,-0.16],["kipas",-0.006,0.066,-0.178,0.006,0.078,-0.162],["kipas",0.003,0.0686,-0.1722,0.02,0.0754,-0.1678],["kipas",-0.0008,0.0543,-0.1722,0.0151,0.0717,-0.1678],["kipas",-0.0077,0.0518,-0.1722,0.0026,0.0698,-0.1678],["kipas",-0.0195,0.0603,-0.1722,-0.0012,0.0737,-0.1678],["kipas",-0.0195,0.0703,-0.1722,-0.0012,0.0837,-0.1678],["kipas",-0.0077,0.0742,-0.1722,0.0026,0.0922,-0.1678],["kipas",-0.0008,0.0723,-0.1722,0.0151,0.0897,-0.1678],["pcb_pendingin",0.046,0.04,-0.156,0.108,0.086,-0.13],["pcb_pendingin",0.05,0.044,-0.1575,0.104,0.082,-0.156],["pcb_pendingin",0.054,0.07,-0.159,0.06,0.076,-0.1575],["pcb_pendingin",0.066,0.07,-0.159,0.072,0.076,-0.1575],["pcb_pendingin",0.108,0.05,-0.152,0.1095,0.07,-0.148],["pcb_pendingin",0.108,0.05,-0.147,0.1095,0.07,-0.143],["pcb_pendingin",0.108,0.05,-0.142,0.1095,0.07,-0.138],["pcb_pendingin",0.108,0.05,-0.137,0.1095,0.07,-0.133],["kabel",0.0349,0.0609,-0.1551,0.0471,0.0631,-0.1419],["kabel",0.0249,0.0609,-0.1711,0.0371,0.0631,-0.1529],["kabel",0.0349,0.0549,-0.1551,0.0471,0.0571,-0.1419],["kabel",0.0249,0.0549,-0.1711,0.0371,0.0571,-0.1529],["pcb_sensor",-0.104,0.0,-0.104,-0.05,0.03,-0.058],["pcb_sensor",-0.1,0.03,-0.1,-0.054,0.0315,-0.062],["pcb_sensor",-0.096,0.0315,-0.096,-0.09,0.0335,-0.09],["pcb_sensor",-0.05,0.01,-0.098,-0.048,0.02,-0.093],["pcb_sensor",-0.1,0.01,-0.058,-0.094,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.09,-0.048,0.02,-0.085],["pcb_sensor",-0.091,0.01,-0.058,-0.085,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.082,-0.048,0.02,-0.077],["pcb_sensor",-0.082,0.01,-0.058,-0.076,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.074,-0.048,0.02,-0.069],["pcb_sensor",-0.073,0.01,-0.058,-0.067,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.066,-0.048,0.02,-0.061],["pcb_sensor",-0.064,0.01,-0.058,-0.058,0.02,-0.056],["suhu_belakang",0.081,0.0677,-0.1138,0.094,0.0763,-0.1052],["suhu_belakang",0.054,0.0684,-0.1131,0.081,0.0756,-0.1059],["suhu_kiri",-0.1138,0.0837,0.007,-0.1052,0.0923,0.02],["suhu_kiri",-0.1131,0.0844,-0.018,-0.1059,0.0916,0.007],["suhu_kanan",0.1052,0.0837,0.007,0.1138,0.0923,0.02],["suhu_kanan",0.1059,0.0844,-0.018,0.1131,0.0916,0.007],["suhu_depan",0.007,0.0837,0.1052,0.02,0.0923,0.1138],["suhu_depan",-0.018,0.0844,0.1059,0.007,0.0916,0.1131],["kabel",0.0924,0.0704,-0.1111,0.1056,0.0736,-0.1079],["kabel",0.1024,0.0002,-0.1136,0.1056,0.0736,-0.1079],["kabel",-0.0316,0.0002,-0.1136,0.1056,0.0034,-0.0904],["kabel",-0.0496,0.0002,-0.0936,-0.0284,0.0096,-0.0904],["kabel",-0.1111,0.0864,0.0184,-0.1079,0.0896,0.0316],["kabel",-0.1136,0.0002,0.0284,-0.1079,0.0896,0.0316],["kabel",-0.1136,0.0002,-0.0116,-0.0984,0.0034,0.0316],["kabel",-0.1016,0.0002,-0.0586,-0.0984,0.0096,-0.0084],["kabel",0.1079,0.0864,0.0184,0.1111,0.0896,0.0316],["kabel",0.1079,0.0002,0.0284,0.1136,0.0896,0.0316],["kabel",0.1104,0.0002,-0.0716,0.1136,0.0034,0.0316],["kabel",-0.0496,0.0002,-0.0716,0.1136,0.0096,-0.0684],["kabel",0.0184,0.0864,0.1079,0.0316,0.0896,0.1111],["kabel",0.0284,0.0002,0.1079,0.0316,0.0896,0.1136],["kabel",-0.0916,0.0002,0.1104,0.0316,0.0034,0.1136],["kabel",-0.0916,0.0002,-0.0586,-0.0884,0.0096,0.1136],["gas",-0.114,0.116,0.036,-0.111,0.154,0.084],["gas",-0.111,0.118,0.068,-0.105,0.127,0.08],["gas",-0.111,0.123,0.038,-0.109,0.127,0.043],["gas",-0.111,0.129,0.038,-0.1095,0.131,0.041],["gas",-0.113,0.11,0.048,-0.111,0.116,0.05],["gas",-0.113,0.11,0.056,-0.111,0.116,0.058],["gas",-0.113,0.11,0.064,-0.111,0.116,0.066],["gas",-0.113,0.11,0.072,-0.111,0.116,0.074],["gas",-0.111,0.1476,0.0386,-0.1108,0.1524,0.0434],["gas",-0.111,0.1476,0.0766,-0.1108,0.1524,0.0814],["gas",-0.111,0.124,0.047,-0.106,0.15,0.073],["gas",-0.106,0.126,0.049,-0.094,0.148,0.071],["gas",-0.0998,0.1265,0.0495,-0.0882,0.1475,0.0705],["kabel",-0.1126,0.0002,0.0824,-0.1094,0.1196,0.0856],["kabel",-0.1126,0.0002,0.0384,-0.0984,0.0034,0.0856],["kabel",-0.1016,0.0002,-0.0316,-0.0824,0.0034,0.0416],["kabel",-0.0856,0.0002,-0.0576,-0.0824,0.0096,-0.0284],["loadcell",-0.06,0.0,0.042,-0.03,0.006,0.062],["loadcell",-0.06,0.006,0.042,0.075,0.019,0.062],["loadcell",0.045,0.019,0.042,0.075,0.025,0.062],["loadcell",-0.0165,0.008,0.042,-0.0075,0.017,0.0623],["loadcell",0.0105,0.008,0.042,0.0195,0.017,0.0623],["loadcell",-0.08,0.025,-0.05,0.1,0.029,0.106],["kabel",-0.0689,0.0029,0.0411,-0.0591,0.0129,0.0479],["kabel",-0.0749,0.0009,0.0091,-0.0671,0.0047,0.0429],["kabel",-0.0759,0.0009,-0.0309,-0.0731,0.0037,0.0109],["kabel",-0.0759,0.0019,-0.0579,-0.0731,0.0129,-0.0291],["kabel",-0.0689,0.0029,0.0435,-0.0591,0.0129,0.0503],["kabel",-0.0739,0.0009,0.0091,-0.0671,0.0047,0.0453],["kabel",-0.0749,0.0009,-0.0309,-0.0721,0.0037,0.0109],["kabel",-0.0749,0.0019,-0.0579,-0.0721,0.0129,-0.0291],["kabel",-0.0689,0.0029,0.0459,-0.0591,0.0129,0.0527],["kabel",-0.0729,0.0009,0.0091,-0.0671,0.0047,0.0477],["kabel",-0.0739,0.0009,-0.0309,-0.0711,0.0037,0.0109],["kabel",-0.0739,0.0019,-0.0579,-0.0711,0.0129,-0.0291],["kabel",-0.0689,0.0029,0.0483,-0.0591,0.0129,0.0551],["kabel",-0.0719,0.0009,0.0091,-0.0671,0.0047,0.0501],["kabel",-0.0729,0.0009,-0.0309,-0.0701,0.0037,0.0109],["kabel",-0.0729,0.0019,-0.0579,-0.0701,0.0129,-0.0291]];
var BOX_INFO={"gas":["Sensor gas (MQ-135)","Mendeteksi gas hasil pembusukan di dalam box."],"hs_dalam":["Heatsink dalam","Sisi dingin pendingin, menyerap panas dari udara di dalam box."],"hs_luar":["Heatsink luar","Sisi panas pendingin, membuang panas ke luar box."],"kipas":["Fan","Untuk mendinginkan heatsink luar."],"loadcell":["Sensor berat (load cell)","Untuk mengukur berat."],"pcb_pendingin":["Device 2 (PCB pendingin)","Di luar box, mengatur Peltier dan fan."],"pcb_sensor":["Device 1 (PCB sensor)","Di dalam box, tempat semua sensor tersambung."],"suhu_belakang":["Sensor suhu (DS18B20) - Belakang","Untuk mendeteksi suhu."],"suhu_depan":["Sensor suhu (DS18B20) - Depan","Untuk mendeteksi suhu."],"suhu_kanan":["Sensor suhu (DS18B20) - Kanan","Untuk mendeteksi suhu."],"suhu_kiri":["Sensor suhu (DS18B20) - Kiri","Untuk mendeteksi suhu."]};

(function () {
  var mv = window.__bxMv || document.currentScript.parentElement;
  window.__bxMv = null;
  // Ketukan hanya untuk memilih komponen: matikan geser-pusat-kamera saat ketuk,
  // geser dua jari, dan animasi petunjuk, supaya tampilan tidak berpindah-pindah.
  mv.setAttribute('disable-tap', '');
  mv.setAttribute('disable-pan', '');
  mv.setAttribute('interaction-prompt', 'none');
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
  // DEBUG sementara: kirim log ke Flutter (dicetak di terminal dengan awalan [BX]).
  function L(m) { try { parent.postMessage('BXLOG ' + m, '*'); } catch (_) {} }
  function who(n) { return n ? (n.nodeName + (n.className ? '.' + String(n.className).split(' ').join('.') : '')) : 'null'; }
  function act() {
    var a = document.activeElement, s = mv.shadowRoot && mv.shadowRoot.activeElement, pa = null;
    try { pa = parent.document.activeElement; } catch (_) {}
    return 'iframe.active=' + who(a) + ' shadow.active=' + who(s) + ' parent.active=' + who(pa);
  }
  L('viewer dimuat, noFocus aktif');
  mv.addEventListener('focusin', function (e) { L('FOCUSIN target=' + who(e.composedPath()[0])); }, true);
  window.addEventListener('scroll', function (e) { L('iframe scroll: ' + who(e.target)); }, true);
  try { parent.addEventListener('scroll', function (e) { L('PARENT scroll: ' + who(e.target) + ' top=' + (e.target.scrollTop || 0)); }, true); } catch (e) { L('parent tidak terbaca: ' + e); }
  var card = mv.querySelector('#bx-card');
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
    var m = mv.getBoundingClientRect(), r, sh = 0;
    card.style.left = '0px'; card.classList.remove('below');
    r = card.getBoundingClientRect();
    if (r.top < m.top + 4) { card.classList.add('below'); r = card.getBoundingClientRect(); }
    if (r.left < m.left + 4) sh = m.left + 4 - r.left; else if (r.right > m.right - 4) sh = m.right - 4 - r.right;
    card.style.left = sh + 'px';
    card.style.setProperty('--sh', sh + 'px');
  }

  mv.addEventListener('pointerdown', function (e) {
    down = [e.clientX, e.clientY]; L('pointerdown ' + act());
    try { cam = snap(); } catch (_) { cam = null; }
  });
  mv.addEventListener('pointerup', function (e) {
    if (!down) return;
    L('pointerup ' + act());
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
    if (!k || !BOX_INFO[k]) { hide(); return; }
    mv.querySelector('#bx-t').textContent = BOX_INFO[k][0];
    mv.querySelector('#bx-d').textContent = BOX_INFO[k][1];
    mv.updateHotspot({name: 'hotspot-info',
      position: hit.position.x + ' ' + hit.position.y + ' ' + hit.position.z});
    card.classList.add('on');
    setTimeout(fit, 80);
  });
})();
</script>
''';

/// Skrip yang sama, dipakai Dart untuk memasangnya sendiri bila skrip di dalam
/// <model-viewer> tidak dijalankan oleh browser.
const String kBoxViewerScript = r'''var BOX_PARTS=[["styro",-0.13,-0.014,-0.13,0.13,0.0,0.13],["styro",-0.13,0.0,-0.13,-0.114,0.17,0.13],["styro",0.114,0.0,-0.13,0.13,0.17,0.13],["styro",-0.114,0.0,-0.13,0.114,0.17,-0.114],["styro",-0.114,0.0,0.114,0.114,0.17,0.13],["hs_dalam",-0.028,0.044,-0.114,0.028,0.1,-0.108],["hs_dalam",-0.026,0.044,-0.108,-0.0225,0.1,-0.084],["hs_dalam",-0.018,0.044,-0.108,-0.0145,0.1,-0.084],["hs_dalam",-0.01,0.044,-0.108,-0.0065,0.1,-0.084],["hs_dalam",-0.002,0.044,-0.108,0.0015,0.1,-0.084],["hs_dalam",0.006,0.044,-0.108,0.0095,0.1,-0.084],["hs_dalam",0.014,0.044,-0.108,0.0175,0.1,-0.084],["hs_dalam",0.022,0.044,-0.108,0.0255,0.1,-0.084],["hs_luar",-0.03,0.044,-0.134,0.03,0.1,-0.13],["hs_luar",-0.028,0.046,-0.16,-0.0245,0.098,-0.134],["hs_luar",-0.0206,0.046,-0.16,-0.0171,0.098,-0.134],["hs_luar",-0.0132,0.046,-0.16,-0.0097,0.098,-0.134],["hs_luar",-0.0058,0.046,-0.16,-0.0023,0.098,-0.134],["hs_luar",0.0016,0.046,-0.16,0.0051,0.098,-0.134],["hs_luar",0.009,0.046,-0.16,0.0125,0.098,-0.134],["hs_luar",0.0164,0.046,-0.16,0.0199,0.098,-0.134],["hs_luar",0.0238,0.046,-0.16,0.0273,0.098,-0.134],["kipas",-0.026,0.046,-0.18,-0.021,0.098,-0.16],["kipas",0.021,0.046,-0.18,0.026,0.098,-0.16],["kipas",-0.021,0.093,-0.18,0.021,0.098,-0.16],["kipas",-0.021,0.046,-0.18,0.021,0.051,-0.16],["kipas",-0.006,0.066,-0.178,0.006,0.078,-0.162],["kipas",0.003,0.0686,-0.1722,0.02,0.0754,-0.1678],["kipas",-0.0008,0.0543,-0.1722,0.0151,0.0717,-0.1678],["kipas",-0.0077,0.0518,-0.1722,0.0026,0.0698,-0.1678],["kipas",-0.0195,0.0603,-0.1722,-0.0012,0.0737,-0.1678],["kipas",-0.0195,0.0703,-0.1722,-0.0012,0.0837,-0.1678],["kipas",-0.0077,0.0742,-0.1722,0.0026,0.0922,-0.1678],["kipas",-0.0008,0.0723,-0.1722,0.0151,0.0897,-0.1678],["pcb_pendingin",0.046,0.04,-0.156,0.108,0.086,-0.13],["pcb_pendingin",0.05,0.044,-0.1575,0.104,0.082,-0.156],["pcb_pendingin",0.054,0.07,-0.159,0.06,0.076,-0.1575],["pcb_pendingin",0.066,0.07,-0.159,0.072,0.076,-0.1575],["pcb_pendingin",0.108,0.05,-0.152,0.1095,0.07,-0.148],["pcb_pendingin",0.108,0.05,-0.147,0.1095,0.07,-0.143],["pcb_pendingin",0.108,0.05,-0.142,0.1095,0.07,-0.138],["pcb_pendingin",0.108,0.05,-0.137,0.1095,0.07,-0.133],["kabel",0.0349,0.0609,-0.1551,0.0471,0.0631,-0.1419],["kabel",0.0249,0.0609,-0.1711,0.0371,0.0631,-0.1529],["kabel",0.0349,0.0549,-0.1551,0.0471,0.0571,-0.1419],["kabel",0.0249,0.0549,-0.1711,0.0371,0.0571,-0.1529],["pcb_sensor",-0.104,0.0,-0.104,-0.05,0.03,-0.058],["pcb_sensor",-0.1,0.03,-0.1,-0.054,0.0315,-0.062],["pcb_sensor",-0.096,0.0315,-0.096,-0.09,0.0335,-0.09],["pcb_sensor",-0.05,0.01,-0.098,-0.048,0.02,-0.093],["pcb_sensor",-0.1,0.01,-0.058,-0.094,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.09,-0.048,0.02,-0.085],["pcb_sensor",-0.091,0.01,-0.058,-0.085,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.082,-0.048,0.02,-0.077],["pcb_sensor",-0.082,0.01,-0.058,-0.076,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.074,-0.048,0.02,-0.069],["pcb_sensor",-0.073,0.01,-0.058,-0.067,0.02,-0.056],["pcb_sensor",-0.05,0.01,-0.066,-0.048,0.02,-0.061],["pcb_sensor",-0.064,0.01,-0.058,-0.058,0.02,-0.056],["suhu_belakang",0.081,0.0677,-0.1138,0.094,0.0763,-0.1052],["suhu_belakang",0.054,0.0684,-0.1131,0.081,0.0756,-0.1059],["suhu_kiri",-0.1138,0.0837,0.007,-0.1052,0.0923,0.02],["suhu_kiri",-0.1131,0.0844,-0.018,-0.1059,0.0916,0.007],["suhu_kanan",0.1052,0.0837,0.007,0.1138,0.0923,0.02],["suhu_kanan",0.1059,0.0844,-0.018,0.1131,0.0916,0.007],["suhu_depan",0.007,0.0837,0.1052,0.02,0.0923,0.1138],["suhu_depan",-0.018,0.0844,0.1059,0.007,0.0916,0.1131],["kabel",0.0924,0.0704,-0.1111,0.1056,0.0736,-0.1079],["kabel",0.1024,0.0002,-0.1136,0.1056,0.0736,-0.1079],["kabel",-0.0316,0.0002,-0.1136,0.1056,0.0034,-0.0904],["kabel",-0.0496,0.0002,-0.0936,-0.0284,0.0096,-0.0904],["kabel",-0.1111,0.0864,0.0184,-0.1079,0.0896,0.0316],["kabel",-0.1136,0.0002,0.0284,-0.1079,0.0896,0.0316],["kabel",-0.1136,0.0002,-0.0116,-0.0984,0.0034,0.0316],["kabel",-0.1016,0.0002,-0.0586,-0.0984,0.0096,-0.0084],["kabel",0.1079,0.0864,0.0184,0.1111,0.0896,0.0316],["kabel",0.1079,0.0002,0.0284,0.1136,0.0896,0.0316],["kabel",0.1104,0.0002,-0.0716,0.1136,0.0034,0.0316],["kabel",-0.0496,0.0002,-0.0716,0.1136,0.0096,-0.0684],["kabel",0.0184,0.0864,0.1079,0.0316,0.0896,0.1111],["kabel",0.0284,0.0002,0.1079,0.0316,0.0896,0.1136],["kabel",-0.0916,0.0002,0.1104,0.0316,0.0034,0.1136],["kabel",-0.0916,0.0002,-0.0586,-0.0884,0.0096,0.1136],["gas",-0.114,0.116,0.036,-0.111,0.154,0.084],["gas",-0.111,0.118,0.068,-0.105,0.127,0.08],["gas",-0.111,0.123,0.038,-0.109,0.127,0.043],["gas",-0.111,0.129,0.038,-0.1095,0.131,0.041],["gas",-0.113,0.11,0.048,-0.111,0.116,0.05],["gas",-0.113,0.11,0.056,-0.111,0.116,0.058],["gas",-0.113,0.11,0.064,-0.111,0.116,0.066],["gas",-0.113,0.11,0.072,-0.111,0.116,0.074],["gas",-0.111,0.1476,0.0386,-0.1108,0.1524,0.0434],["gas",-0.111,0.1476,0.0766,-0.1108,0.1524,0.0814],["gas",-0.111,0.124,0.047,-0.106,0.15,0.073],["gas",-0.106,0.126,0.049,-0.094,0.148,0.071],["gas",-0.0998,0.1265,0.0495,-0.0882,0.1475,0.0705],["kabel",-0.1126,0.0002,0.0824,-0.1094,0.1196,0.0856],["kabel",-0.1126,0.0002,0.0384,-0.0984,0.0034,0.0856],["kabel",-0.1016,0.0002,-0.0316,-0.0824,0.0034,0.0416],["kabel",-0.0856,0.0002,-0.0576,-0.0824,0.0096,-0.0284],["loadcell",-0.06,0.0,0.042,-0.03,0.006,0.062],["loadcell",-0.06,0.006,0.042,0.075,0.019,0.062],["loadcell",0.045,0.019,0.042,0.075,0.025,0.062],["loadcell",-0.0165,0.008,0.042,-0.0075,0.017,0.0623],["loadcell",0.0105,0.008,0.042,0.0195,0.017,0.0623],["loadcell",-0.08,0.025,-0.05,0.1,0.029,0.106],["kabel",-0.0689,0.0029,0.0411,-0.0591,0.0129,0.0479],["kabel",-0.0749,0.0009,0.0091,-0.0671,0.0047,0.0429],["kabel",-0.0759,0.0009,-0.0309,-0.0731,0.0037,0.0109],["kabel",-0.0759,0.0019,-0.0579,-0.0731,0.0129,-0.0291],["kabel",-0.0689,0.0029,0.0435,-0.0591,0.0129,0.0503],["kabel",-0.0739,0.0009,0.0091,-0.0671,0.0047,0.0453],["kabel",-0.0749,0.0009,-0.0309,-0.0721,0.0037,0.0109],["kabel",-0.0749,0.0019,-0.0579,-0.0721,0.0129,-0.0291],["kabel",-0.0689,0.0029,0.0459,-0.0591,0.0129,0.0527],["kabel",-0.0729,0.0009,0.0091,-0.0671,0.0047,0.0477],["kabel",-0.0739,0.0009,-0.0309,-0.0711,0.0037,0.0109],["kabel",-0.0739,0.0019,-0.0579,-0.0711,0.0129,-0.0291],["kabel",-0.0689,0.0029,0.0483,-0.0591,0.0129,0.0551],["kabel",-0.0719,0.0009,0.0091,-0.0671,0.0047,0.0501],["kabel",-0.0729,0.0009,-0.0309,-0.0701,0.0037,0.0109],["kabel",-0.0729,0.0019,-0.0579,-0.0701,0.0129,-0.0291]];
var BOX_INFO={"gas":["Sensor gas (MQ-135)","Mendeteksi gas hasil pembusukan di dalam box."],"hs_dalam":["Heatsink dalam","Sisi dingin pendingin, menyerap panas dari udara di dalam box."],"hs_luar":["Heatsink luar","Sisi panas pendingin, membuang panas ke luar box."],"kipas":["Fan","Untuk mendinginkan heatsink luar."],"loadcell":["Sensor berat (load cell)","Untuk mengukur berat."],"pcb_pendingin":["Device 2 (PCB pendingin)","Di luar box, mengatur Peltier dan fan."],"pcb_sensor":["Device 1 (PCB sensor)","Di dalam box, tempat semua sensor tersambung."],"suhu_belakang":["Sensor suhu (DS18B20) - Belakang","Untuk mendeteksi suhu."],"suhu_depan":["Sensor suhu (DS18B20) - Depan","Untuk mendeteksi suhu."],"suhu_kanan":["Sensor suhu (DS18B20) - Kanan","Untuk mendeteksi suhu."],"suhu_kiri":["Sensor suhu (DS18B20) - Kiri","Untuk mendeteksi suhu."]};

(function () {
  var mv = window.__bxMv || document.currentScript.parentElement;
  window.__bxMv = null;
  // Ketukan hanya untuk memilih komponen: matikan geser-pusat-kamera saat ketuk,
  // geser dua jari, dan animasi petunjuk, supaya tampilan tidak berpindah-pindah.
  mv.setAttribute('disable-tap', '');
  mv.setAttribute('disable-pan', '');
  mv.setAttribute('interaction-prompt', 'none');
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
  // DEBUG sementara: kirim log ke Flutter (dicetak di terminal dengan awalan [BX]).
  function L(m) { try { parent.postMessage('BXLOG ' + m, '*'); } catch (_) {} }
  function who(n) { return n ? (n.nodeName + (n.className ? '.' + String(n.className).split(' ').join('.') : '')) : 'null'; }
  function act() {
    var a = document.activeElement, s = mv.shadowRoot && mv.shadowRoot.activeElement, pa = null;
    try { pa = parent.document.activeElement; } catch (_) {}
    return 'iframe.active=' + who(a) + ' shadow.active=' + who(s) + ' parent.active=' + who(pa);
  }
  L('viewer dimuat, noFocus aktif');
  mv.addEventListener('focusin', function (e) { L('FOCUSIN target=' + who(e.composedPath()[0])); }, true);
  window.addEventListener('scroll', function (e) { L('iframe scroll: ' + who(e.target)); }, true);
  try { parent.addEventListener('scroll', function (e) { L('PARENT scroll: ' + who(e.target) + ' top=' + (e.target.scrollTop || 0)); }, true); } catch (e) { L('parent tidak terbaca: ' + e); }
  var card = mv.querySelector('#bx-card');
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
    var m = mv.getBoundingClientRect(), r, sh = 0;
    card.style.left = '0px'; card.classList.remove('below');
    r = card.getBoundingClientRect();
    if (r.top < m.top + 4) { card.classList.add('below'); r = card.getBoundingClientRect(); }
    if (r.left < m.left + 4) sh = m.left + 4 - r.left; else if (r.right > m.right - 4) sh = m.right - 4 - r.right;
    card.style.left = sh + 'px';
    card.style.setProperty('--sh', sh + 'px');
  }

  mv.addEventListener('pointerdown', function (e) {
    down = [e.clientX, e.clientY]; L('pointerdown ' + act());
    try { cam = snap(); } catch (_) { cam = null; }
  });
  mv.addEventListener('pointerup', function (e) {
    if (!down) return;
    L('pointerup ' + act());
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
    if (!k || !BOX_INFO[k]) { hide(); return; }
    mv.querySelector('#bx-t').textContent = BOX_INFO[k][0];
    mv.querySelector('#bx-d').textContent = BOX_INFO[k][1];
    mv.updateHotspot({name: 'hotspot-info',
      position: hit.position.x + ' ' + hit.position.y + ' ' + hit.position.z});
    card.classList.add('on');
    setTimeout(fit, 80);
  });
})();
''';
