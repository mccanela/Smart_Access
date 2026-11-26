import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/crypto_utils.dart'; // Ajuste o caminho se necessário
import '../../core/config/api_config.dart'; // Ajuste o caminho se necessário

class EquipamentosApi {
  /// Busca a lista de equipamentos (regras) baseada no condomínio
  static Future<List<dynamic>> carregarEquipamentos() async {
    final prefs = await SharedPreferences.getInstance();
    final encryptedCondominioId = prefs.getString('condominio_id') ?? '';
    final encryptedToken = prefs.getString('tokensessao_txt') ?? '';

    final tokenSessao =
        (encryptedToken.isNotEmpty) ? decryptText(encryptedToken) : '';
    if (tokenSessao.isEmpty) {
      throw Exception('Sessão inválida. Token não encontrado.');
    }

    final condominioId = (encryptedCondominioId.isNotEmpty)
        ? decryptText(encryptedCondominioId)
        : '';

    final url =
        Uri.parse(ApiConfig.getEndpoint('equipamento', 'equipamentoregralist'));
    final payload = {'condominio_id': condominioId};

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $tokenSessao',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data']['regras'] ?? [];
    } else {
      throw Exception('Erro na API (${response.statusCode}): ${response.body}');
    }
  }

  /// Busca a lista de botoeiras ativas no condomínio
  static Future<List<dynamic>> listarEquipamentosBotoeira() async {
    final prefs = await SharedPreferences.getInstance();
    final encryptedCondominioId = prefs.getString('condominio_id') ?? '';
    final encryptedToken = prefs.getString('tokensessao_txt') ?? '';

    final tokenSessao =
        (encryptedToken.isNotEmpty) ? decryptText(encryptedToken) : '';
    if (tokenSessao.isEmpty) {
      throw Exception('Sessão inválida. Token não encontrado.');
    }

    final condominioId = (encryptedCondominioId.isNotEmpty)
        ? decryptText(encryptedCondominioId)
        : '';

    final url =
        Uri.parse(ApiConfig.getEndpoint('equipamento', 'equipamentolist'));
    final payload = {"condominio_id": int.tryParse(condominioId) ?? 0};

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $tokenSessao',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      List<dynamic> equipamentos = [];

      if (data['data'] is Map && data['data']['botoeiras'] != null) {
        equipamentos = data['data']['botoeiras'];
      }

      return List.from(equipamentos);
    } else {
      throw Exception('Erro na API (${response.statusCode}): ${response.body}');
    }
  }

  /// Aciona a botoeira selecionada
  static Future<void> enviarComandoBotoeira(
      Map<String, dynamic> equipamento) async {
    final prefs = await SharedPreferences.getInstance();
    final encryptedCondominioId = prefs.getString('condominio_id') ?? '';
    final condominioId = (encryptedCondominioId.isNotEmpty)
        ? decryptText(encryptedCondominioId)
        : '';
    final encryptedToken = prefs.getString('tokensessao_txt') ?? '';
    final tokenSessao =
        (encryptedToken.isNotEmpty) ? decryptText(encryptedToken) : '';

    final encryptedUsuarioId = prefs.getString('usuario_id') ?? '';
    final usuarioId = (encryptedUsuarioId.isNotEmpty)
        ? int.tryParse(decryptText(encryptedUsuarioId)) ?? 0
        : 0;

    if (tokenSessao.isEmpty) {
      throw Exception('Sessão inválida. Token não encontrado.');
    }

    // Nota: Reaproveita o endpoint controleatualizacaoIns, porém com a flag 'B' e tipo comando 2072
    final url = Uri.parse(
        ApiConfig.getEndpoint('equipamento', 'controleatualizacaoIns'));

    final payload = {
      "condominio_id": int.tryParse(condominioId) ?? 0,
      "id": usuarioId,
      "tipocomando": 2072,
      "tiporegra": 118,
      "tipoequipamento_id": 0,
      "leitor_id": equipamento['leitor_id'] ?? 0,
      "acao_flg": "B"
    };

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $tokenSessao',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('Falha ao acionar equipamento (${response.statusCode})');
    }
  }

  /// Dispara a atualização para o leitor específico.
  /// Origem Entrada Avulsa: [pessoaCadastroId] no 'id' e tiporegra 485.
  /// Origem Edição Convidados: [reservaConvidadoId] no 'id' e tiporegra 459
  /// (tem prioridade se ambos forem informados).
  static Future<void> dispararAtualizacaoIns(
    String leitorId, {
    int? pessoaCadastroId,
    int? reservaConvidadoId,
  }) async {
    final isConvidado = reservaConvidadoId != null;
    final id = isConvidado ? reservaConvidadoId : pessoaCadastroId;
    final tipoRegra = isConvidado ? 459 : 485;

    final prefs = await SharedPreferences.getInstance();
    final encryptedCondominioId = prefs.getString('condominio_id') ?? '';
    final encryptedToken = prefs.getString('tokensessao_txt') ?? '';

    final tokenSessao =
        (encryptedToken.isNotEmpty) ? decryptText(encryptedToken) : '';
    if (tokenSessao.isEmpty) {
      throw Exception('Sessão inválida. Token não encontrado.');
    }

    final condominioId = (encryptedCondominioId.isNotEmpty)
        ? decryptText(encryptedCondominioId)
        : '';

    // ATENÇÃO: Verifique se o primeiro parâmetro do getEndpoint (módulo) e o nome do endpoint estão corretos para a sua estrutura!
    final url = Uri.parse(
        ApiConfig.getEndpoint('equipamento', 'controleatualizacaoIns'));

    final payload = {
      'condominio_id': condominioId,
      'leitor_id': leitorId,
      'tipocomando': 2074,
      'tiporegra': tipoRegra,
      'acao_flg': 'X',
      'id': id,
    };

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $tokenSessao',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('Erro na API (${response.statusCode}): ${response.body}');
    }
  }
}
