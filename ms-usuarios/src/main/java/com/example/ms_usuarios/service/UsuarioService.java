package com.example.ms_usuarios.service;

import com.example.ms_usuarios.dto.AltaUsuarioRequest;

import java.util.Map;

public interface UsuarioService {
    void registrarUsuario(AltaUsuarioRequest request);
    Map<String, Object> iniciarSesion(String email, String password);
    Map<String, Object> verificarAcceso(Integer idUsuario, String token);
}
