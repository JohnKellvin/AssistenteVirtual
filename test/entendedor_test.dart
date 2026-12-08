import 'package:flutter_test/flutter_test.dart';
import 'package:jarvis_android/entendedor.dart';

// Referência: segunda-feira, 7 de dezembro de 2026, 10:00.
final agora = DateTime(2026, 12, 7, 10, 0);

String? quando(String frase) {
  final a = Entendedor.quando(frase, agora);
  if (a == null) return null;
  String d2(int n) => n.toString().padLeft(2, '0');
  final d = a.quando;
  return '${d.year}-${d2(d.month)}-${d2(d.day)} ${d2(d.hour)}:${d2(d.minute)}';
}

void main() {
  group('horário e data', () {
    test('alarme às 7', () => expect(quando('alarme às 7'), '2026-12-08 07:00'));
    test('alarme às sete e meia', () => expect(quando('alarme às sete e meia'), '2026-12-08 07:30'));
    test('me acorda às 6 e quinze', () => expect(quando('me acorda às 6 e quinze'), '2026-12-08 06:15'));
    test('alarme as 15h30', () => expect(quando('alarme as 15h30'), '2026-12-07 15:30'));
    test('alarme às 15:45', () => expect(quando('alarme às 15:45'), '2026-12-07 15:45'));
    test('alarme meio-dia', () => expect(quando('alarme meio-dia'), '2026-12-07 12:00'));
    test('alarme meio dia e meia', () => expect(quando('alarme meio dia e meia'), '2026-12-07 12:30'));
    test('alarme meia noite', () => expect(quando('alarme meia noite'), '2026-12-08 00:00'));
    test('marca dentista amanhã às 15', () => expect(quando('marca dentista amanhã às 15'), '2026-12-08 15:00'));
    test('dentista amanhã às 3 da tarde', () => expect(quando('dentista amanhã às 3 da tarde'), '2026-12-08 15:00'));
    test('reunião segunda às 9', () => expect(quando('reunião segunda às 9'), '2026-12-14 09:00'));
    test('reunião sexta às 14h', () => expect(quando('reunião sexta às 14h'), '2026-12-11 14:00'));
    test('daqui a duas horas', () => expect(quando('daqui a duas horas'), '2026-12-07 12:00'));
    test('em 30 minutos', () => expect(quando('em 30 minutos'), '2026-12-07 10:30'));
    test('daqui a uma hora e meia', () => expect(quando('daqui a uma hora e meia'), '2026-12-07 11:30'));
    test('em meia hora', () => expect(quando('em meia hora'), '2026-12-07 10:30'));
    test('quinze para as três da tarde', () => expect(quando('quinze para as três da tarde'), '2026-12-07 14:45'));
    test('quinze pras três', () => expect(quando('quinze pras três'), '2026-12-08 02:45'));
    test('três menos quinze da tarde', () => expect(quando('três menos quinze da tarde'), '2026-12-07 14:45'));
    test('quinze para meia noite', () => expect(quando('quinze para meia noite'), '2026-12-07 23:45'));
    test('dia 20 às 15', () => expect(quando('dia 20 às 15'), '2026-12-20 15:00'));
    test('dia 20 de dezembro às 15', () => expect(quando('dia 20 de dezembro às 15'), '2026-12-20 15:00'));
    test('20/12 às 15:30', () => expect(quando('20/12 às 15:30'), '2026-12-20 15:30'));
    test('dia 5 às 9', () => expect(quando('dia 5 às 9'), '2027-01-05 09:00'));
    test('5 de dezembro às 9', () => expect(quando('5 de dezembro às 9'), '2027-12-05 09:00'));
    test('hoje às 8', () => expect(quando('hoje às 8'), '2026-12-07 08:00'));
    test('amanhã', () => expect(quando('amanhã'), '2026-12-08 09:00'));
    test('depois de amanhã às 10 horas', () => expect(quando('depois de amanhã às 10 horas'), '2026-12-09 10:00'));
    test('às oito da noite', () => expect(quando('às oito da noite'), '2026-12-07 20:00'));
    test('às 8 da manhã', () => expect(quando('às 8 da manhã'), '2026-12-08 08:00'));
    test('às vinte e uma', () => expect(quando('às vinte e uma'), '2026-12-07 21:00'));
    test('às uma da tarde', () => expect(quando('às uma da tarde'), '2026-12-07 13:00'));
    test('semana que vem', () => expect(quando('semana que vem'), '2026-12-14 09:00'));
    test('quarta da semana que vem às 10', () => expect(quando('quarta da semana que vem às 10'), '2026-12-16 10:00'));
    test('às 25', () => expect(quando('às 25'), null));
    test('às 7 e meia da noite', () => expect(quando('às 7 e meia da noite'), '2026-12-07 19:30'));
    test('alarme às sete e quarenta e cinco', () => expect(quando('alarme às sete e quarenta e cinco'), '2026-12-08 07:45'));
    test('daqui a 3 dias às 14', () => expect(quando('daqui a 3 dias às 14'), '2026-12-10 14:00'));
    test('quando', () => expect(quando('quando'), null));
    test('marca um dentista dia 20 às 3 da tarde', () => expect(quando('marca um dentista dia 20 às 3 da tarde'), '2026-12-20 15:00'));
    test('me lembra de ligar para o joão às 15', () => expect(quando('me lembra de ligar para o joão às 15'), '2026-12-07 15:00'));
    test('me lembra daqui a 10 minutos de tirar o bolo', () => expect(quando('me lembra daqui a 10 minutos de tirar o bolo'), '2026-12-07 10:10'));
    test('me acorda às cinco da manhã', () => expect(quando('me acorda às cinco da manhã'), '2026-12-08 05:00'));
    test('reunião quinta-feira às 10h30', () => expect(quando('reunião quinta-feira às 10h30'), '2026-12-10 10:30'));
    test('dentista dia 31 às 9', () => expect(quando('dentista dia 31 às 9'), '2026-12-31 09:00'));
  });

  group('duração', () {
    test('timer de 5 minutos', () => expect(Entendedor.duracao('timer de 5 minutos'), 300));
    test('timer de uma hora e meia', () => expect(Entendedor.duracao('timer de uma hora e meia'), 5400));
    test('timer de 30 segundos', () => expect(Entendedor.duracao('timer de 30 segundos'), 30));
    test('timer de meia hora', () => expect(Entendedor.duracao('timer de meia hora'), 1800));
    test('timer de dois minutos e trinta segundos', () => expect(Entendedor.duracao('timer de dois minutos e trinta segundos'), 150));
    test('timer de 1 hora', () => expect(Entendedor.duracao('timer de 1 hora'), 3600));
    test('timer de dez minutos', () => expect(Entendedor.duracao('timer de dez minutos'), 600));
    test('liga um timer', () => expect(Entendedor.duracao('liga um timer'), null));
  });

  group('título', () {
    test('marca dentista amanhã às 15', () => expect(Entendedor.titulo('marca dentista amanhã às 15', Entendedor.gatilhoEvento, 'Compromisso'), 'Dentista'));
    test('marca um dentista amanhã às quinze horas', () => expect(Entendedor.titulo('marca um dentista amanhã às quinze horas', Entendedor.gatilhoEvento, 'Compromisso'), 'Dentista'));
    test('agenda reunião com a Maria dia 20 às 14h30', () => expect(Entendedor.titulo('agenda reunião com a Maria dia 20 às 14h30', Entendedor.gatilhoEvento, 'Compromisso'), 'Reunião com a Maria'));
    test('me lembra de ligar para o João às 3 da tarde', () => expect(Entendedor.titulo('me lembra de ligar para o João às 3 da tarde', Entendedor.gatilhoLembrete, 'Lembrete'), 'Ligar para o João'));
    test('me lembra daqui a 10 minutos de tirar o bolo', () => expect(Entendedor.titulo('me lembra daqui a 10 minutos de tirar o bolo', Entendedor.gatilhoLembrete, 'Lembrete'), 'Tirar o bolo'));
    test('me avisa que a reunião é amanhã às nove', () => expect(Entendedor.titulo('me avisa que a reunião é amanhã às nove', Entendedor.gatilhoLembrete, 'Lembrete'), 'A reunião é'));
    test('marca na agenda consulta quinta-feira às 10h30', () => expect(Entendedor.titulo('marca na agenda consulta quinta-feira às 10h30', Entendedor.gatilhoEvento, 'Compromisso'), 'Consulta'));
    test('marca amanhã às 15', () => expect(Entendedor.titulo('marca amanhã às 15', Entendedor.gatilhoEvento, 'Compromisso'), 'Compromisso'));
    test('cria um evento aniversário da Ana dia 25 de dezembro', () => expect(Entendedor.titulo('cria um evento aniversário da Ana dia 25 de dezembro', Entendedor.gatilhoEvento, 'Compromisso'), 'Aniversário da Ana'));
    test('me lembra de comprar pão meio-dia', () => expect(Entendedor.titulo('me lembra de comprar pão meio-dia', Entendedor.gatilhoLembrete, 'Lembrete'), 'Comprar pão'));
  });

  group('avisos', () {
    test('horário que já passou vira amanhã com aviso', () {
      final a = Entendedor.quando('alarme às 7', agora)!;
      expect(a.aviso, isNotNull);
    });
    test('hoje com hora passada marca passado', () {
      final a = Entendedor.quando('hoje às 8', agora)!;
      expect(a.passado, isTrue);
    });
    test('só a data fica sem hora', () {
      final a = Entendedor.quando('amanhã', agora)!;
      expect(a.semHora, isTrue);
    });
  });

  group('falar', () {
    test('amanhã às 15 horas', () => expect(Entendedor.falar(DateTime(2026, 12, 8, 15), agora), 'amanhã às 15 horas'));
    test('meio-dia', () => expect(Entendedor.falar(DateTime(2026, 12, 7, 12), agora), 'hoje ao meio-dia'));
    test('minutos', () => expect(Entendedor.falar(DateTime(2026, 12, 7, 15, 30), agora), 'hoje às 15 e 30'));
    test('dia distante', () => expect(Entendedor.falar(DateTime(2026, 12, 20, 15), agora), 'dia 20 de dezembro às 15 horas'));
  });
}
