/// Match explicit country labels/codes without assigning a country to genres.
String _normalCountry(String input) {
  var n=input.toLowerCase();
  const accent={'à':'a','á':'a','â':'a','ä':'a','ã':'a','å':'a','é':'e','è':'e','ê':'e','ë':'e',
    'í':'i','ì':'i','î':'i','ï':'i','ó':'o','ò':'o','ô':'o','ö':'o','õ':'o','ú':'u','ù':'u','û':'u','ü':'u',
    'ç':'c','ñ':'n','ş':'s','ğ':'g','ı':'i','ø':'o','ł':'l','’':' '};
  accent.forEach((a,b)=>n=n.replaceAll(a,b));
  return n.replaceAll(RegExp(r'[^a-z0-9\u0600-\u06ff\u0400-\u04ff]+'),' ').trim();
}
const _countries=<String,String>{
  'algeria':'DZ','algerie':'DZ','الجزائر':'DZ','belgium':'BE','belgique':'BE','belgie':'BE','بلجيكا':'BE',
  'morocco':'MA','maroc':'MA','المغرب':'MA','france':'FR','فرنسا':'FR','canada':'CA','كندا':'CA',
  'egypt':'EG','egypte':'EG','مصر':'EG','germany':'DE','deutschland':'DE','allemagne':'DE','ألمانيا':'DE',
  'italy':'IT','italie':'IT','italia':'IT','إيطاليا':'IT','spain':'ES','espagne':'ES','espana':'ES','إسبانيا':'ES',
  'netherlands':'NL','nederland':'NL','pays bas':'NL','holland':'NL','هولندا':'NL',
  'tunisia':'TN','tunisie':'TN','تونس':'TN','united kingdom':'GB','royaume uni':'GB','المملكة المتحدة':'GB','britain':'GB',
  'united states':'US','etats unis':'US','america':'US','أمريكا':'US','امريكا':'US',
  'turkey':'TR','turkiye':'TR','turquie':'TR','تركيا':'TR','portugal':'PT','البرتغال':'PT',
  'saudi arabia':'SA','arabie saoudite':'SA','السعودية':'SA','united arab emirates':'AE','emirats arabes unis':'AE','الإمارات':'AE',
  'qatar':'QA','قطر':'QA','kuwait':'KW','koweit':'KW','الكويت':'KW','iraq':'IQ','irak':'IQ','العراق':'IQ',
  'lebanon':'LB','liban':'LB','لبنان':'LB','syria':'SY','syrie':'SY','سوريا':'SY','jordan':'JO','jordanie':'JO','الأردن':'JO',
  'palestine':'PS','فلسطين':'PS','switzerland':'CH','suisse':'CH','سويسرا':'CH','austria':'AT','autriche':'AT','sterreich':'AT',
  'poland':'PL','pologne':'PL','ukraine':'UA','украина':'UA','україна':'UA','أوكرانيا':'UA',
  'india':'IN','inde':'IN','pakistan':'PK','china':'CN','chine':'CN','japan':'JP','japon':'JP',
  'brazil':'BR','bresil':'BR','brasil':'BR','mexico':'MX','mexique':'MX','australia':'AU','australie':'AU',
  'sweden':'SE','suede':'SE','norway':'NO','norvege':'NO','denmark':'DK','danemark':'DK','finland':'FI','finlande':'FI',
  'greece':'GR','grece':'GR','ireland':'IE','irlande':'IE','iceland':'IS','islande':'IS','luxembourg':'LU',
  'romania':'RO','roumanie':'RO','bulgaria':'BG','bulgarie':'BG','serbia':'RS','serbie':'RS','croatia':'HR','croatie':'HR',
  'czech republic':'CZ','czechia':'CZ','tchequie':'CZ','slovakia':'SK','slovaquie':'SK','slovenia':'SI','slovenie':'SI',
  'hungary':'HU','hongrie':'HU','russia':'RU','russie':'RU','россия':'RU','belarus':'BY','lithuania':'LT','lituanie':'LT',
  'latvia':'LV','lettonie':'LV','estonia':'EE','estonie':'EE','moldova':'MD','moldavie':'MD','georgia':'GE','georgie':'GE',
  'armenia':'AM','armenie':'AM','azerbaijan':'AZ','albania':'AL','albanie':'AL','bosnia':'BA','bosnie':'BA',
  'montenegro':'ME','north macedonia':'MK','malta':'MT','malte':'MT','cyprus':'CY','chypre':'CY',
  'libya':'LY','libye':'LY','ليبيا':'LY','sudan':'SD','soudan':'SD','السودان':'SD','mauritania':'MR','mauritanie':'MR','موريتانيا':'MR',
  'senegal':'SN','mali':'ML','nigeria':'NG','ghana':'GH','cameroon':'CM','cameroun':'CM','kenya':'KE','ethiopia':'ET','ethiopie':'ET',
  'south africa':'ZA','afrique du sud':'ZA','ivory coast':'CI','cote d ivoire':'CI','angola':'AO','tanzania':'TZ','tanzanie':'TZ',
  'oman':'OM','عمان':'OM','bahrain':'BH','bahrein':'BH','البحرين':'BH','yemen':'YE','اليمن':'YE','iran':'IR','إيران':'IR',
  'afghanistan':'AF','afghan':'AF','bangladesh':'BD','sri lanka':'LK','nepal':'NP','indonesia':'ID','indonesie':'ID',
  'malaysia':'MY','malaisie':'MY','singapore':'SG','singapour':'SG','thailand':'TH','thailande':'TH',
  'vietnam':'VN','philippines':'PH','south korea':'KR','coree du sud':'KR','taiwan':'TW','hong kong':'HK',
  'argentina':'AR','argentine':'AR','chile':'CL','chili':'CL','colombia':'CO','colombie':'CO','peru':'PE','perou':'PE',
  'ecuador':'EC','equateur':'EC','venezuela':'VE','uruguay':'UY','paraguay':'PY','bolivia':'BO','bolivie':'BO',
  'cuba':'CU','haiti':'HT','jamaica':'JM','jamaique':'JM','dominican republic':'DO','republique dominicaine':'DO',
  'new zealand':'NZ','nouvelle zelande':'NZ','israel':'IL','إسرائيل':'IL',
};
const _codes=<String,String>{
  'DZ':'DZ','ALG':'DZ','BE':'BE','BEL':'BE','MA':'MA','MAR':'MA','FR':'FR','FRA':'FR','CA':'CA','CAN':'CA',
  'EG':'EG','EGY':'EG','DE':'DE','GER':'DE','DEU':'DE','IT':'IT','ITA':'IT','ES':'ES','ESP':'ES','NL':'NL','NLD':'NL',
  'TN':'TN','TUN':'TN','UK':'GB','GB':'GB','GBR':'GB','US':'US','USA':'US','TR':'TR','TUR':'TR','PT':'PT','POR':'PT',
  'SA':'SA','KSA':'SA','AE':'AE','UAE':'AE','QA':'QA','KW':'KW','IQ':'IQ','LB':'LB','SY':'SY','JO':'JO','PS':'PS',
  'CH':'CH','AT':'AT','PL':'PL','UA':'UA','IN':'IN','IND':'IN','PK':'PK','CN':'CN','CHN':'CN','JP':'JP','JPN':'JP',
  'BR':'BR','BRA':'BR','MX':'MX','AU':'AU','AUS':'AU','SE':'SE','SWE':'SE','NO':'NO','DK':'DK','FI':'FI','GR':'GR',
  'IE':'IE','IS':'IS','LU':'LU','RO':'RO','BG':'BG','RS':'RS','HR':'HR','CZ':'CZ','SK':'SK','SI':'SI','HU':'HU',
  'RU':'RU','RUS':'RU','BY':'BY','LT':'LT','LV':'LV','EE':'EE','MD':'MD','GE':'GE','AM':'AM','AZ':'AZ','AL':'AL','BA':'BA',
  'ME':'ME','MK':'MK','MT':'MT','CY':'CY','LY':'LY','SD':'SD','MR':'MR','SN':'SN','ML':'ML','NG':'NG','GH':'GH',
  'CM':'CM','KE':'KE','ET':'ET','ZA':'ZA','CI':'CI','AO':'AO','TZ':'TZ','OM':'OM','BH':'BH','YE':'YE','IR':'IR',
  'AF':'AF','BD':'BD','LK':'LK','NP':'NP','ID':'ID','MY':'MY','SG':'SG','TH':'TH','VN':'VN','PH':'PH','KR':'KR','TW':'TW','HK':'HK',
  'AR':'AR','CL':'CL','CO':'CO','PE':'PE','EC':'EC','VE':'VE','UY':'UY','PY':'PY','BO':'BO','CU':'CU','HT':'HT','JM':'JM',
  'DO':'DO','NZ':'NZ','IL':'IL',
};
String? categoryCountryCode(String label){
  final found=<String>{};
  final runes=label.runes.toList();
  for(var i=0;i+1<runes.length;i++){
    final a=runes[i],b=runes[i+1];
    if(a>=0x1f1e6&&a<=0x1f1ff&&b>=0x1f1e6&&b<=0x1f1ff){
      final code=String.fromCharCodes([a-127397,b-127397]);
      if(_codes.containsValue(code))found.add(code);i++;
    }
  }
  final normal=_normalCountry(label);
  final padded=' $normal ';
  for(final alias in _countries.entries){
    if(padded.contains(' ${alias.key} '))found.add(alias.value);
  }
  final prefix=RegExp(r'^\s*(?:[\[\(\|]+\s*)?([A-Za-z]{2,3})(?=\s|[\]\)\|:_/\-]|$)').firstMatch(label);
  if(prefix!=null){
    final raw=prefix.group(1)!;
    final code=_codes[raw.toUpperCase()];
    // "AR" is frequently language shorthand for Arabic, not Argentina.
    if(code!=null&&raw.toUpperCase()!='AR'&&(raw==raw.toUpperCase()||normal==raw.toLowerCase()))found.add(code);
  }
  for(final part in label.split(RegExp(r'[|•:\[\]()_]+'))){
    final word=part.trim();
    if(word.length>=2&&word.length<=3&&word==word.toUpperCase()&&word!='AR'){
      final code=_codes[word];if(code!=null)found.add(code);
    }
  }
  return found.length==1?found.single:null;
}

String? categoryCountryName(String code,String lang){
  const names=<String,List<String>>{
    'BE':['Belgium','بلجيكا','Belgique','België'],'MA':['Morocco','المغرب','Maroc','Marokko'],
    'FR':['France','فرنسا','France','Frankrijk'],'DZ':['Algeria','الجزائر','Algérie','Algerije'],
    'TN':['Tunisia','تونس','Tunisie','Tunesië'],'EG':['Egypt','مصر','Égypte','Egypte'],
    'NL':['Netherlands','هولندا','Pays-Bas','Nederland'],'DE':['Germany','ألمانيا','Allemagne','Duitsland'],
    'ES':['Spain','إسبانيا','Espagne','Spanje'],'IT':['Italy','إيطاليا','Italie','Italië'],
    'GB':['United Kingdom','المملكة المتحدة','Royaume-Uni','Verenigd Koninkrijk'],
    'US':['United States','الولايات المتحدة','États-Unis','Verenigde Staten'],'CA':['Canada','كندا','Canada','Canada'],
    'TR':['Türkiye','تركيا','Turquie','Turkije'],'PT':['Portugal','البرتغال','Portugal','Portugal'],
    'SA':['Saudi Arabia','السعودية','Arabie saoudite','Saoedi-Arabië'],'AE':['UAE','الإمارات','Émirats arabes unis','VAE'],
    'QA':['Qatar','قطر','Qatar','Qatar'],'CH':['Switzerland','سويسرا','Suisse','Zwitserland'],
    'UA':['Ukraine','أوكرانيا','Ukraine','Oekraïne'],'RU':['Russia','روسيا','Russie','Rusland'],
    'PL':['Poland','بولندا','Pologne','Polen'],'BR':['Brazil','البرازيل','Brésil','Brazilië'],
    'AU':['Australia','أستراليا','Australie','Australië'],'IE':['Ireland','أيرلندا','Irlande','Ierland'],
  };
  final localized=names[code];
  if(localized!=null)return localized[{'ar':1,'fr':2,'nl':3}[lang]??0];
  for(final entry in _countries.entries){
    if(entry.value==code&&RegExp(r'^[a-z ]+$').hasMatch(entry.key)){
      return entry.key.split(' ').map((word)=>word.isEmpty?word:word[0].toUpperCase()+word.substring(1)).join(' ');
    }
  }
  return null;
}
