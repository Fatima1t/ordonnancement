/// Parse une durée saisie au clavier : virgule FR, espaces, espaces insécables
double parseDureeMinutes(String raw, {double defaut = 10.0}) {//parse la durée saisie au clavier    
  var t = raw.trim().replaceAll('\u00A0', ' ');//trim le texte
  if (t.isEmpty) {
    return defaut;
  }
  t = t.replaceAll(',', '.').replaceAll(RegExp(r'\s'), '');//remplace les virgules par des points et les espaces par des espaces insécables
  var v = double.tryParse(t);//convertit le texte en nombre flottant
  if (v != null) {
    return v;//retourne le nombre flottant  
  }
  final m = RegExp(r'-?\d+\.?\d*').firstMatch(t);
  if (m != null) {
    v = double.tryParse(m.group(0)!);//convertit le texte en nombre flottant
    if (v != null) {
      return v;//retourne le nombre flottant  
    }
  }
  return defaut;//retourne la durée par défaut
}
