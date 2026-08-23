package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.Cuenta;
import oracle.jdbc.OracleTypes;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.sql.CallableStatement;
import java.sql.ResultSet;

@Repository
public class AuthDao {

    @Autowired
    private JdbcTemplate jdbc;

    public Cuenta login(String username, String password) {
        return jdbc.execute(
            "{call PKG_CUENTA.login(?, ?, ?)}",
            (CallableStatement cs) -> {
                cs.setString(1, username);
                cs.setString(2, password);
                cs.registerOutParameter(3, OracleTypes.CURSOR);
                cs.execute();
                try (ResultSet rs = (ResultSet) cs.getObject(3)) {
                    if (rs != null && rs.next()) {
                        Cuenta c = new Cuenta();
                        c.setIdCuenta(rs.getLong("id_cuenta"));
                        c.setUsername(rs.getString("username"));
                        c.setRol(rs.getString("rol"));
                        long idCli = rs.getLong("id_cliente");
                        c.setIdCliente(rs.wasNull() ? null : idCli);
                        long idRep = rs.getLong("id_repartidor");
                        c.setIdRepartidor(rs.wasNull() ? null : idRep);
                        c.setNombreActor(rs.getString("nombre_actor"));
                        return c;
                    }
                }
                return null;
            }
        );
    }
}
