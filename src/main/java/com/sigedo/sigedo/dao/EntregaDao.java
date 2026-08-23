package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.Entrega;
import oracle.jdbc.OracleTypes;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

/** Llama PKG_ENTREGA para asignacion y seguimiento de entregas. */
@Repository
public class EntregaDao {

    @Autowired
    private JdbcTemplate jdbc;

    /**
     * Llama PKG_ENTREGA.asignar_repartidor.
     * ORA-20502 si repartidor no disponible.
     * ORA-20508 si pedido no esta en estado RECIBIDO.
     */
    /**
     * Llama PKG_ENTREGA.asignar_repartidor.
     * Firma: (p_id_pedido IN, p_id_repartidor IN, p_id_direccion IN, p_id_nuevo OUT)
     * Requiere que el pago del pedido esté en estado PAGADO antes de asignar.
     */
    public void asignar(Long idPedido, Long idRepartidor, Long idDireccion) {
        jdbc.execute(
            "{call PKG_ENTREGA.asignar_repartidor(?,?,?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idPedido);
                cs.setLong(2, idRepartidor);
                cs.setLong(3, idDireccion);
                cs.registerOutParameter(4, Types.NUMERIC); // p_id_nuevo OUT
                cs.execute();
                return null;
            }
        );
    }

    /** Llama PKG_ENTREGA.registrar_pago. */
    public void registrarPago(Long idPedido, BigDecimal monto) {
        jdbc.execute(
            "{call PKG_ENTREGA.registrar_pago(?,?,?)}",   // 3 params: id_pedido IN, monto IN, id_nuevo OUT
            (CallableStatement cs) -> {
                cs.setLong(1, idPedido);
                cs.setBigDecimal(2, monto);
                cs.registerOutParameter(3, Types.NUMERIC); // p_id_nuevo OUT
                cs.execute();
                return null;
            }
        );
    }

    /** Llama PKG_ENTREGA.marcar_pagado. */
    public void confirmarPago(Long idPago) {
        jdbc.execute(
            "{call PKG_ENTREGA.marcar_pagado(?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idPago);
                cs.execute();
                return null;
            }
        );
    }

    /**
     * Llama PKG_ENTREGA.marcar_entregado.
     * ORA-20501 si el pago no esta confirmado.
     */
    public void marcarEntregado(Long idEntrega) {
        jdbc.execute(
            "{call PKG_ENTREGA.marcar_entregado(?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idEntrega);
                cs.execute();
                return null;
            }
        );
    }

    /**
     * Marca una entrega como CANCELADO y guarda el motivo del fallo.
     * Actualiza ent_estado y observaciones directamente en ENTREGA.
     */
    public void marcarFallido(Long idEntrega, String observacion) {
        jdbc.update(
            "UPDATE ENTREGA SET ent_estado = 'CANCELADO', " +
            "       observaciones = ?, " +
            "       intentos = NVL(intentos, 0) + 1 " +
            "WHERE  id_entrega = ? AND ent_estado = 'EN_CAMINO'",
            observacion, idEntrega
        );
    }

    /**
     * Entregas asignadas a un repartidor — SQL directo para incluir observaciones.
     * Columnas: id_entrega, id_pedido, ent_estado, observaciones, intentos,
     *           fecha_asignacion, fecha_entrega, direccion (concatenada)
     */
    public List<Entrega> porRepartidor(Long idRepartidor) {
        return jdbc.query(
            "SELECT E.id_entrega, E.id_pedido, E.ent_estado, " +
            "       E.observaciones, NVL(E.intentos, 0) AS intentos, " +
            "       E.fecha_asignacion, E.fecha_entrega, " +
            "       D.calle || ', ' || D.ciudad AS direccion " +
            "FROM   ENTREGA E " +
            "LEFT JOIN DIRECCION_ENTREGA D ON D.id_direccion = E.id_direccion " +
            "WHERE  E.id_repartidor = ? " +
            "ORDER  BY E.fecha_asignacion DESC",
            (rs, rowNum) -> mapearPorRepartidor(rs),
            idRepartidor
        );
    }

    /**
     * Llama PKG_ENTREGA.consultar_todos (admin).
     * Cursor retorna: id_entrega, id_pedido, repartidor (alias),
     *                 cliente (alias), ent_estado, fecha_asignacion, fecha_entrega
     */
    public List<Entrega> listarTodas() {
        return jdbc.execute(
            "{call PKG_ENTREGA.consultar_todos(?)}",
            (CallableStatement cs) -> {
                cs.registerOutParameter(1, OracleTypes.CURSOR);
                cs.execute();
                List<Entrega> lista = new ArrayList<>();
                try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                    while (rs != null && rs.next()) lista.add(mapearLista(rs));
                }
                return lista;
            }
        );
    }

    /**
     * Pedidos en estado RECIBIDO (aun sin asignar a repartidor).
     * Usa SQL directo porque el cursor PKG_ENTREGA.consultar_pendientes_admin
     * retorna datos de PEDIDO, no de ENTREGA.
     */
    public List<Entrega> pendientesAdmin() {
        return jdbc.query(
            "SELECT P.id_pedido, C.nombre AS cliente, P.ped_estado, " +
            "       P.valor_total, P.fecha_solicitud " +
            "FROM   PEDIDO P JOIN CLIENTE C ON C.id_cliente = P.id_cliente " +
            "WHERE  P.ped_estado = 'RECIBIDO' " +
            "ORDER  BY P.fecha_solicitud",
            (rs, rowNum) -> {
                Entrega e = new Entrega();
                e.setIdPedido(rs.getLong("id_pedido"));
                e.setEntEstado(rs.getString("ped_estado"));
                return e;
            }
        );
    }

    /**
     * Mapper para consultar_todos.
     * Columnas: id_entrega, id_pedido, repartidor, cliente,
     *           ent_estado, fecha_asignacion, fecha_entrega
     */
    private Entrega mapearLista(ResultSet rs) throws java.sql.SQLException {
        Entrega e = new Entrega();
        e.setIdEntrega(rs.getLong("id_entrega"));
        e.setIdPedido(rs.getLong("id_pedido"));
        e.setNombreRepartidor(rs.getString("repartidor")); // alias en el cursor
        e.setEntEstado(rs.getString("ent_estado"));
        Date fa = rs.getDate("fecha_asignacion");
        e.setFechaAsignacion(fa != null ? fa.toLocalDate() : null);
        Date fe = rs.getDate("fecha_entrega");
        e.setFechaEntrega(fe != null ? fe.toLocalDate() : null);
        // direccionCompleta, observaciones, intentos no están en este cursor → null/0
        return e;
    }

    /**
     * Mapper para consultar_por_repartidor.
     * Columnas: id_entrega, id_pedido, cliente, telefono,
     *           direccion, ent_estado, fecha_asignacion, fecha_entrega,
     *           valor_total, productos
     */
    private Entrega mapearPorRepartidor(ResultSet rs) throws java.sql.SQLException {
        Entrega e = new Entrega();
        e.setIdEntrega(rs.getLong("id_entrega"));
        e.setIdPedido(rs.getLong("id_pedido"));
        e.setDireccionCompleta(rs.getString("direccion"));
        e.setEntEstado(rs.getString("ent_estado"));
        e.setObservaciones(rs.getString("observaciones"));
        e.setIntentos(rs.getInt("intentos"));
        Date fa = rs.getDate("fecha_asignacion");
        e.setFechaAsignacion(fa != null ? fa.toLocalDate() : null);
        Date fe = rs.getDate("fecha_entrega");
        e.setFechaEntrega(fe != null ? fe.toLocalDate() : null);
        return e;
    }
}
