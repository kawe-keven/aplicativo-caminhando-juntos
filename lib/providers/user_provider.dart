import 'package:caminhandojuntos/models/user_model.dart';
import 'package:caminhandojuntos/services/auth_api_client.dart';
import 'package:caminhandojuntos/services/logger_service.dart';
import 'package:caminhandojuntos/services/user_storage_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

final userStorageServiceProvider = Provider((ref) => UserStorageService());

final userProvider = StateNotifierProvider<UserNotifier, UserModel>((ref) {
  final storage = ref.watch(userStorageServiceProvider);
  return UserNotifier(storage);
});

class UserNotifier extends StateNotifier<UserModel> {
  final UserStorageService _storage;

  UserNotifier(this._storage) : super(UserModel());

  /// Inicializa o estado do usuário a partir do cache local.
  Future<void> init() async {
    final user = await _storage.getUser();
    if (user != null) {
      state = user;
    }
  }

  void updateName(String name) {
    state = state.copyWith(name: name);
  }

  void updateAge(int age) {
    if (age >= 0 && age <= 130) {
      state = state.copyWith(age: age);
    }
  }

  void updatePhone(String phone) {
    state = state.copyWith(phone: phone);
  }

  void updateEmergencyContacts(List<EmergencyContact> contacts) {
    state = state.copyWith(emergencyContacts: contacts);
  }

  void addEmergencyContact(EmergencyContact contact) {
    if (state.emergencyContacts.length < 3) {
      state = state.copyWith(emergencyContacts: [...state.emergencyContacts, contact]);
    }
  }

  void removeEmergencyContact(int index) {
    final list = List<EmergencyContact>.from(state.emergencyContacts);
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      state = state.copyWith(emergencyContacts: list);
    }
  }

  void updateEmergencyContactName(String name) {
    final contacts = List<EmergencyContact>.from(state.emergencyContacts);
    if (contacts.isNotEmpty) {
      contacts[0] = EmergencyContact(name: name, phone: contacts[0].phone);
    } else {
      contacts.add(EmergencyContact(name: name, phone: ''));
    }
    state = state.copyWith(emergencyContacts: contacts);
  }

  void updateEmergencyContactPhone(String phone) {
    final contacts = List<EmergencyContact>.from(state.emergencyContacts);
    if (contacts.isNotEmpty) {
      contacts[0] = EmergencyContact(name: contacts[0].name, phone: phone);
    } else {
      contacts.add(EmergencyContact(name: '', phone: phone));
    }
    state = state.copyWith(emergencyContacts: contacts);
  }

  /// Finaliza o cadastro e sincroniza com o Backend Java.
  Future<void> completeRegistration() async {
    await Permission.phone.request();
    
    try {
      final authClient = AuthApiClient();
      final phoneToUse = state.phone.isNotEmpty ? state.phone : (state.emergencyContactPhone.isNotEmpty ? state.emergencyContactPhone : '(11) 98765-4321');

      // 1) Login / Auto-registro no backend Java
      await authClient.login(phoneToUse, '1234');

      // 2) Envio do perfil completo para /users/register
      final contactsDto = state.emergencyContacts.map((c) => {
        'name': c.name,
        'phone': c.phone,
      }).toList();

      await authClient.registerProfile({
        'name': state.name,
        'age': state.age,
        'emergencyContacts': contactsDto,
      });
    } catch (e) {
      AppLogger.e('Aviso: Falha ao comunicar com o backend Java no registro, prosseguindo localmente', e);
    }

    state = state.copyWith(isRegistered: true);
    await _storage.saveUser(state);
  }

  /// Atualiza dados existentes (perfil).
  Future<void> updateUser() async {
    await Permission.phone.request();
    try {
      final authClient = AuthApiClient();
      final contactsDto = state.emergencyContacts.map((c) => {
        'name': c.name,
        'phone': c.phone,
      }).toList();

      await authClient.registerProfile({
        'name': state.name,
        'age': state.age,
        'emergencyContacts': contactsDto,
      });
    } catch (e) {
      AppLogger.e('Aviso: Falha ao atualizar perfil no backend Java', e);
    }
    await _storage.saveUser(state);
  }

  /// Reseta o usuário (Logout).
  Future<void> logout() async {
    await _storage.clearUser();
    state = UserModel();
  }

  bool isFormValid() {
    return state.name.trim().isNotEmpty && 
           state.emergencyContacts.isNotEmpty &&
           state.emergencyContacts.first.name.trim().isNotEmpty &&
           state.emergencyContacts.first.phone.trim().length >= 10;
  }
}
