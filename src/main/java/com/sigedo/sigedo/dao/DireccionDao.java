package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.DireccionEntrega;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public class DireccionDao {

    @Autowired
    private JdbcTemplate jdbc;

    /** Lista todas las direcciones activas con el nombre del cliente. */
    public List<DireccionEntrega> listarTodas() {
        return jdbc.query(
            "SELECT D.id_direccion, D.id_cliente, C.nombre AS nombre_cliente, " +
            "       D.calle, D.barrio, D.ciudad " +
            "FROM   DIRECCION_ENTREGA D " +
            "JOIN   CLIENTE C ON C.id_cliente = D.id_cliente " +
            "WHERE  D.activa = 'S' " +
            "ORDER  BY C.nombre, D.ciudad",
            (rs, rowNum) -> {
                DireccionEntrega d = new DireccionEntrega();
                d.setIdDireccion(rs.getLong("id_direccion"));
                d.setIdCliente(rs.getLong("id_cliente"));
                d.setNombreCliente(rs.getString("nombre_cliente"));
                d.setCalle(rs.getString("calle"));
                d.setBarrio(rs.getString("barrio"));
                d.setCiudad(rs.getString("ciudad"));
                return d;
            }
        );
    }

    /** Lista las direcciones activas de un cliente especifico. */
    public List<DireccionEntrega> porCliente(Long idCliente) {
        return jdbc.query(
            "SELECT id_direccion, id_cliente, calle, barrio, ciudad " +
            "FROM   DIRECCION_ENTREGA " +
            "WHERE  id_cliente = ? AND activa = 'S' " +
            "ORDER  BY id_direccion",
            (rs, rowNum) -> {
                DireccionEntrega d = new DireccionEntrega();
                d.setIdDireccion(rs.getLong("id_direccion"));
                d.setIdCliente(rs.getLong("id_cliente"));
                d.setCalle(rs.getString("calle"));
                d.setBarrio(rs.getString("barrio"));
                d.setCiudad(rs.getString("ciudad"));
                return d;
            },
            idCliente
        );
    }
}
