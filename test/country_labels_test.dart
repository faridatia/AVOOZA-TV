import 'package:flutter_test/flutter_test.dart';
import '../lib/country_labels.dart';

void main(){
  test('recognizes actual country names, prefixes and existing flags',(){
    expect(categoryCountryCode('France'),'FR');
    expect(categoryCountryCode('[BE] BELGIUM | FHD'),'BE');
    expect(categoryCountryCode('VIP | Maroc | HD'),'MA');
    expect(categoryCountryCode('FR - HD'),'FR');
    expect(categoryCountryCode('🇩🇿 Algeria'),'DZ');
    expect(categoryCountryCode('Pays-Bas'),'NL');
    expect(categoryCountryCode('المغرب'),'MA');
    expect(categoryCountryCode('UK | SPORTS'),'GB');
    expect(categoryCountryName('BE','fr'),'Belgique');
  });
  test('does not assign country flags to genres or ambiguous labels',(){
    expect(categoryCountryCode('Documentary'),isNull);
    expect(categoryCountryCode('AR | Arabic'),isNull);
    expect(categoryCountryCode('France | Belgium'),isNull);
    expect(categoryCountryCode('Sports'),isNull);
  });
}
