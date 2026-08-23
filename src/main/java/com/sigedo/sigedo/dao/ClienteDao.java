package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.Cliente;
import oracle.jdbc.OracleTypes;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.sql.CallableStatement;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

@Repository
public class ClienteDao {

    @Autowired
    private JdbcTemplate jdbc;

    /** Registra un cliente y devuelve el ID generado (p_id_nuevo OUT). */
    public Long registrar(String nombre, String telefono, String direccion,
                          String username, String password) {
        return jdbc.execute(
            "{call PKG_CLIENTE.registrar(?,?,?,?,?,?)}",   // 6 params: 5 IN + p_id_nuevo OUT
            (CallableStatement cs) -> {
                cs.setString(1, nombre);
                cs.setString(2, telefono);
                cs.setString(3, direccion);
                cs.setString(4, username);
                cs.setString(5, password);
                cs.registerOutParameter(6, Types.NUMERIC); // p_id_nuevo OUT
                cs.execute();
                return cs.getLong(6);
            }
        );
    }

    public void actualizar(Long idCliente, String nombre, String telefono, String direccion) {
        jdbc.execute(
            "{call PKG_CLIENTE.actualizar(?,?,?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idCliente);
                cs.setString(2, nombre);
                cs.setString(3, telefono);
                cs.setString(4, direccion);
                cs.execute();
                return null;
            }
        );
    }

    public List<Cliente> listarTodos() {
        return jdbc.execute(
            "{call PKG_CLIENTE.consultar_todos(?)}",
            (CallableStatement cs) -> {
                cs.registerOutParameter(1, OracleTypes.CURSOR);
                cs.execute();
                List<Cliente> lista = new ArrayList<>();
                try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                    while (rs != null && rs.next()) lista.add(mapear(rs));
                }
                return lista;
            }
        );
    }

    public Cliente buscarPorId(Long idCliente) {
        return jdbc.execute(
            "{call PKG_CLIENTE.consultar_por_id(?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idCliente);
                cs.registerOutParameter(2, OracleTypes.CURSOR);
                cs.execute();
                try (ResultSet rs = (ResultSet) cs.getObject(2)) {
                    if (rs != null && rs.next()) return mapear(rs);
                }
                return null;
            }
        );
    }

    private Cliente mapear(ResultSet rs) throws java.sql.SQLException {
        Cliente c = new Cliente();
        c.setIdCliente(rs.getLong("id_cliente"));
        c.setNombre(rs.getString("nombre"));
        c.setTelefono(rs.getString("telefono"));
        c.setDireccion(rs.getString("direccion"));
        c.setCorreo(rs.getString("correo"));
        c.setCliEstado(rs.getString("cli_estado"));
        Date fecha = rs.getDate("fecha_registro");
        c.setFechaRegistro(fecha != null ? fecha.toLocalDate() : null);
        return c;
    }
}
