.pragma library

// Where the planets are, for the orbit diagram widget. No QML in here, so it can be tested with plain node.
//
// Method: the approximate Keplerian elements of E. M. Standish (JPL, "Keplerian Elements for Approximate
// Positions of the Major Planets", valid 1800 to 2050, good to a fraction of a degree for these planets).
// Each planet has its elements at J2000 and how fast each one changes per century.
//   a  size of the orbit (AU)       e  how stretched it is        I  tilt (deg)
//   L  mean longitude (deg)         w  longitude of perihelion    O  longitude of the ascending node
// To edit: change a row, or add a planet; every row is [a, e, I, L, w, O] then the same six rates.

var D2R = Math.PI / 180;

var PLANETS = [
  { name: "MERCURY", tag: "Me", el: [0.38709927, 0.20563593, 7.00497902, 252.25032350, 77.45779628, 48.33076593], rate: [0.00000037, 0.00001906, -0.00594749, 149472.67411175, 0.16047689, -0.12534081] },
  { name: "VENUS",   tag: "V",  el: [0.72333566, 0.00677672, 3.39467605, 181.97909950, 131.60246718, 76.67984255], rate: [0.00000390, -0.00004107, -0.00078890, 58517.81538729, 0.00268329, -0.27769418] },
  { name: "EARTH",   tag: "E",  el: [1.00000261, 0.01671123, -0.00001531, 100.46457166, 102.93768193, 0.0], rate: [0.00000562, -0.00004392, -0.01294668, 35999.37244981, 0.32327364, 0.0] },
  { name: "MARS",    tag: "Ma", el: [1.52371034, 0.09339410, 1.84969142, -4.55343205, -23.94362959, 49.55953891], rate: [0.00001847, 0.00007882, -0.00813131, 19140.30268499, 0.44441088, -0.29257343] },
  { name: "JUPITER", tag: "J",  el: [5.20288700, 0.04838624, 1.30439695, 34.39644051, 14.72847983, 100.47390909], rate: [-0.00011607, -0.00013253, -0.00183714, 3034.74612775, 0.21252668, 0.20469106] },
  { name: "SATURN",  tag: "S",  el: [9.53667594, 0.05386179, 2.48599187, 49.95424423, 92.59887831, 113.66242448], rate: [-0.00125060, -0.00050991, 0.00193609, 1222.49362201, -0.41897216, -0.28867794] },
  { name: "URANUS",  tag: "U",  el: [19.18916464, 0.04725744, 0.77263783, 313.23810451, 170.95427630, 74.01692503], rate: [-0.00196176, -0.00004397, -0.00242939, 428.48202785, 0.40805281, 0.04240589] },
  { name: "NEPTUNE", tag: "N",  el: [30.06992276, 0.00859048, 1.77004347, -55.12002969, 44.96476227, 131.78422574], rate: [0.00026291, 0.00005105, 0.00035372, 218.45945325, -0.32241464, -0.00508664] }
];

var OUTER_AU = 30.07;                  // Neptune's orbit, the edge of the diagram

function centuries(ms) {
  return (ms / 86400000 + 2440587.5 - 2451545.0) / 36525;
}

// the planet's elements at a time (T in centuries since J2000)
function elementsAt(p, T) {
  var out = [];
  for (var i = 0; i < 6; i++)
    out.push(p.el[i] + p.rate[i] * T);
  return out;
}

// eccentric anomaly E from the mean anomaly M (radians): Newton steps on  E - e sin E = M
function kepler(M, e) {
  var E = e < 0.8 ? M : Math.PI;
  for (var i = 0; i < 12; i++)
    E -= (E - e * Math.sin(E) - M) / (1 - e * Math.cos(E));
  return E;
}

// a point of the orbit in the ecliptic plane (x, y in AU, the sun at 0,0) for an eccentric anomaly E
function pointAt(el, E) {
  var a = el[0], e = el[1], I = el[2] * D2R, w = (el[4] - el[5]) * D2R, O = el[5] * D2R;
  var xp = a * (Math.cos(E) - e);
  var yp = a * Math.sqrt(1 - e * e) * Math.sin(E);
  var cw = Math.cos(w), sw = Math.sin(w), cO = Math.cos(O), sO = Math.sin(O), cI = Math.cos(I);
  return {
    x: (cw * cO - sw * sO * cI) * xp + (-sw * cO - cw * sO * cI) * yp,
    y: (cw * sO + sw * cO * cI) * xp + (-sw * sO + cw * cO * cI) * yp
  };
}

// where the planet is at a time (ms since 1970): { x, y (AU), lon (heliocentric longitude, degrees) }
function position(p, ms) {
  var el = elementsAt(p, centuries(ms));
  var M = (((el[3] - el[4]) % 360) + 540) % 360 - 180;
  var pt = pointAt(el, kepler(M * D2R, el[1]));
  pt.lon = ((Math.atan2(pt.y, pt.x) / D2R) + 360) % 360;
  return pt;
}

// the orbit as a closed list of points, `steps` of them
function orbit(p, ms, steps) {
  var el = elementsAt(p, centuries(ms));
  var out = [];
  for (var i = 0; i <= steps; i++)
    out.push(pointAt(el, i / steps * 2 * Math.PI));
  return out;
}

// Distance on the diagram. The real sizes run from 0.4 to 30 AU, so a square root squeezes them to fit:
// the inner planets stay readable and Neptune still lands on the edge. Returns 0 to 1.
function squeeze(au) {
  return Math.sqrt(au / OUTER_AU);
}
