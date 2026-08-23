package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.Repartidor;
import oracle.jdbc.OracleTypes;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.sql.CallableStatement;
import java.sql.ResultSet;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

/** Llama PKG_REPARTIDOR para el CRUD de repartidores. */
@Repository
public class RepartidorDao {

    @Autowired
    private JdbcTemplate jdbc;

    /**
     * Llama PKG_REPARTIDOR.registrar.
     * El procedimiento tiene 6 parámetros: 5 IN + 1 OUT (p_id_nuevo).
     */
    public void registrar(String nombre, String telefono, String tipoVehiculo,
                          String username, String password) {
        jdbc.execute(
            "{call PKG_REPARTIDOR.registrar(?,?,?,?,?,?)}",
            (CallableStatement cs) -> {
                cs.setString(1, nombre);
                cs.setString(2, telefono);
                cs.setString(3, tipoVehiculo);
                cs.setString(4, username);
                cs.setString(5, password);
                cs.registerOutParameter(6, Types.NUMERIC); // p_id_nuevo OUT
                cs.execute();
                return null;
            }
        );
    }

    /** Llama PKG_REPARTIDOR.actualizar. */
    public void actualizar(Long idRepartidor, String nombre, String telefono, String tipoVehiculo) {
        jdbc.execute(
            "{call PKG_REPARTIDOR.actualizar(?,?,?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idRepartidor);
                cs.setString(2, nombre);
                cs.setString(3, telefono);
                cs.setString(4, tipoVehiculo);
                cs.execute();
                return null;
            }
        );
    }

    /**
     * Llama PKG_REPARTIDOR.consultar_todos.
     * Cursor retorna: id_repartidor, nombre, telefono, estado_laboral,
     *                 estado_operativo, tipo_vehiculo  (sin fecha_ingreso)
     */
    public List<Repartidor> listarTodos() {
        return jdbc.execute(
            "{call PKG_REPARTIDOR.consultar_todos(?)}",
            (CallableStatement cs) -> {
                cs.registerOutParameter(1, OracleTypes.CURSOR);
                cs.execute();
                List<Repartidor> lista = new ArrayList<>();
                try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                    while (rs != null && rs.next()) lista.add(mapear(rs));
                }
                return lista;
            }
        );
    }

    /** Llama PKG_REPARTIDOR.consultar_por_id. */
    public Repartidor buscarPorId(Long idRepartidor) {
        return jdbc.execute(
            "{call PKG_REPARTIDOR.consultar_por_id(?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idRepartidor);
                cs.registerOutParameter(2, OracleTypes.CURSOR);
                cs.execute();
                try (ResultSet rs = (ResultSet) cs.getObject(2)) {
                    if (rs != null && rs.next()) return mapear(rs);
                }
                return null;
            }
        );
    }

    /**
     * Llama PKG_REPARTIDOR.consultar_disponibles.
     * Cursor retorna solo: id_repartidor, nombre, telefono, tipo_vehiculo
     * (sin estado_laboral, estado_operativo, fecha_ingreso)
     */
    public List<Repartidor> disponibles() {
        return jdbc.execute(
            "{call PKG_REPARTIDOR.consultar_disponibles(?)}",
            (CallableStatement cs) -> {
                cs.registerOutParameter(1, OracleTypes.CURSOR);
                cs.execute();
                List<Repartidor> lista = new ArrayList<>();
                try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                    while (rs != null && rs.next()) lista.add(mapearDisponible(rs));
                }
                return lista;
            }
        );
    }

    /**
     * Query directa que incluye fecha_ingreso (el procedimiento almacenado no la retorna).
     * Usada en la tabla de administración donde la columna "Ingreso" debe mostrarse.
     */
    public List<Repartidor> listarTodosConFecha() {
        return jdbc.query(
            "SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, " +
            "       tipo_vehiculo, fecha_ingreso " +
            "FROM   REPARTIDOR " +
            "ORDER  BY nombre",
            (rs, rowNum) -> {
                Repartidor r = new Repartidor();
                r.setIdRepartidor(rs.getLong("id_repartidor"));
                r.setNombre(rs.getString("nombre"));
                r.setTelefono(rs.getString("telefono"));
                r.setEstadoLaboral(rs.getString("estado_laboral"));
                r.setEstadoOperativo(rs.getString("estado_operativo"));
                r.setTipoVehiculo(rs.getString("tipo_vehiculo"));
                java.sql.Date d = rs.getDate("fecha_ingreso");
                if (d != null) r.setFechaIngreso(d.toLocalDate());
                return r;
            }
        );
    }

    /**
     * Mapper completo — para consultar_todos y consultar_por_id.
     * Columnas: id_repartidor, nombre, telefono, estado_laboral,
     *           estado_operativo, tipo_vehiculo
     */
    private Repartidor mapear(ResultSet rs) throws java.sql.SQLException {
        Repartidor r = new Repartidor();
        r.setIdRepartidor(rs.getLong("id_repartidor"));
        r.setNombre(rs.getString("nombre"));
        r.setTelefono(rs.getString("telefono"));
        r.setEstadoLaboral(rs.getString("estado_laboral"));
        r.setEstadoOperativo(rs.getString("estado_operativo"));
        r.setTipoVehiculo(rs.getString("tipo_vehiculo"));
        // fecha_ingreso no está incluida en ningún cursor del paquete
        return r;
    }

    /**
     * Mapper reducido — para consultar_disponibles.
     * Columnas: id_repartidor, nombre, telefono, tipo_vehiculo
     */
    private Repartidor mapearDisponible(ResultSet rs) throws java.sql.SQLException {
        Repartidor r = new Repartidor();
        r.setIdRepartidor(rs.getLong("id_repartidor"));
        r.setNombre(rs.getString("nombre"));
        r.setTelefono(rs.getString("telefono"));
        r.setTipoVehiculo(rs.getString("tipo_vehiculo"));
        return r;
    }
}
