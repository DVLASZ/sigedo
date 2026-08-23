package com.sigedo.sigedo.dao;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.util.List;

/** Consultas directas a DOMINIO_TIPO_VEHICULO. */
@Repository
public class DominioDao {

    @Autowired
    private JdbcTemplate jdbc;

    /**
     * Lista los tipos de vehiculo activos.
     * Se usa para llenar el select del formulario de repartidor.
     */
    public List<String> tiposVehiculo() {
        return jdbc.queryForList(
            "SELECT tipo FROM DOMINIO_TIPO_VEHICULO WHERE activo = 'S' ORDER BY tipo",
            String.class
        );
    }
}
