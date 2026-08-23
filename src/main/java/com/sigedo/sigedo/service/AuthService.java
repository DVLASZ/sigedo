package com.sigedo.sigedo.service;

import com.sigedo.sigedo.dao.AuthDao;
import com.sigedo.sigedo.model.Cuenta;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

@Service
public class AuthService {

    @Autowired
    private AuthDao authDao;

    /**
     * Autentica al usuario.
     * Lanza DataAccessException (ORA-20001) si las credenciales son invalidas.
     */
    public Cuenta login(String username, String password) {
        return authDao.login(username, password);
    }
}
