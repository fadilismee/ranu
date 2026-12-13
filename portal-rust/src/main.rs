use axum::{
    extract::{Path, State},
    http::{header, HeaderValue, Method, StatusCode},
    middleware,
    response::{
        sse::{Event, KeepAlive, Sse},
        IntoResponse, Response,
    },
    routing::{delete, get, patch, post},
    Json, Router,
};
use base64::{engine::general_purpose::STANDARD as BASE64, Engine as _};
use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::{
    convert::Infallible,
    sync::{Arc, Mutex},
    time::Duration,
};
use tokio::sync::broadcast;
use tokio_stream::{wrappers::BroadcastStream, Stream, StreamExt};
use tower_http::cors::{Any, CorsLayer};

#[derive(Clone)]
struct AppState {
    db: Arc<Mutex<Connection>>,
    tx: broadcast::Sender<String>,
}

fn notify(state: &AppState, event_type: &str) {
    let ts = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .unwrap_or_default()
        .as_millis();
    let _ = state.tx.send(json!({ "type": event_type, "ts": ts }).to_string());
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PatchReportBody {
    handling_status: String,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateCompetitionBody {
    id: Option<String>,
    title: String,
    organizer: String,
    category: Option<String>,
    level: Option<String>,
    deadline_label: Option<String>,
    prize_summary: Option<String>,
    description: Option<String>,
    timeline_text: Option<String>,
    requirements_text: Option<String>,
    prep_tips_text: Option<String>,
    url: Option<String>,
    poster_url: Option<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct ChildReportDto {
    id: String,
    reference_code: String,
    region_name: String,
    sub_type: String,
    reporter_role: String,
    location_area: String,
    chronology: String,
    handling_status: String,
    created_at: String,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct CompetitionDto {
    id: String,
    title: String,
    organizer: String,
    category: String,
    level: String,
    deadline_label: String,
    prize_summary: String,
    description: String,
    requirements_text: String,
    url: String,
    poster_url: String,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateProgramBody {
    id: Option<String>,
    title: String,
    kind: String, // "kelas" | "seminar"
    creator_name: String,
    university: String,
    category: Option<String>,
    is_free: bool,
    price_idr: Option<i64>,
    schedule_label: Option<String>,
    format: Option<String>,
    quota: Option<i64>,
    poster_url: Option<String>,
    meeting_link: Option<String>,
    description: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateDonationBody {
    id: Option<String>,
    title: String,
    organizer: String,
    category: Option<String>,
    target_idr: i64,
    deadline_label: Option<String>,
    poster_url: Option<String>,
    payment_info: Option<String>,
    description: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ContributeDonationBody {
    amount_idr: i64,
    #[allow(dead_code)]
    donor_name: Option<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct ProgramDto {
    id: String,
    title: String,
    kind: String,
    creator_name: String,
    university: String,
    category: String,
    is_free: bool,
    price_idr: i64,
    schedule_label: String,
    format: String,
    quota: i64,
    enrolled_count: i64,
    poster_url: String,
    meeting_link: String,
    description: String,
    status: String,
    created_at: String,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct DonationDto {
    id: String,
    title: String,
    organizer: String,
    category: String,
    target_idr: i64,
    collected_idr: i64,
    donor_count: i64,
    deadline_label: String,
    poster_url: String,
    payment_info: String,
    description: String,
    status: String,
    created_at: String,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PatchUserBody {
    xp: Option<i64>,
    coins: Option<i64>,
    streak_days: Option<i64>,
    map_level: Option<i64>,
    education_level: Option<String>,
    major_track: Option<String>,
    nearest_bem: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateCommunityBody {
    name: String,
    topic: String,
    level_tag: String,
    city: String,
    schedule_label: Option<String>,
    description: Option<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct CommunityDto {
    id: String,
    name: String,
    topic: String,
    level_tag: String,
    city: String,
    member_count: i64,
    schedule_label: String,
    description: String,
    created_by: String,
    created_at: String,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct AiLogDto {
    id: String,
    region_name: String,
    action: String,
    summary: String,
    detail_reason: String,
    iteration: i64,
    created_at: String,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct StudentDto {
    id: String,
    display_name: String,
    education_level: String,
    major_track: String,
    city: String,
    nearest_bem: String,
    xp: i64,
    coins: i64,
    streak_days: i64,
    map_level: i64,
}

async fn health() -> Json<Value> {
    Json(json!({ "ok": true, "service": "ranu-portal-rust", "engine": "axum+sqlite" }))
}

async fn get_overview(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let total_students: i64 = conn
        .query_row("SELECT COUNT(*) FROM youth_profile", [], |r| r.get(0))
        .unwrap_or(0);
    let total_reports: i64 = conn
        .query_row("SELECT COUNT(*) FROM child_reports_private", [], |r| r.get(0))
        .unwrap_or(0);
    let total_comps: i64 = conn
        .query_row("SELECT COUNT(*) FROM youth_competitions", [], |r| r.get(0))
        .unwrap_or(0);
    let total_comms: i64 = conn
        .query_row("SELECT COUNT(*) FROM youth_communities", [], |r| r.get(0))
        .unwrap_or(0);
    let escalated_count: i64 = conn
        .query_row(
            "SELECT COUNT(*) FROM child_reports_private WHERE UPPER(handling_status) LIKE '%ESKALASI%' OR UPPER(handling_status) LIKE '%UPTD%' OR UPPER(handling_status) LIKE '%PENDAMPINGAN%' OR UPPER(handling_status) LIKE '%DITERUSKAN%'",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0);
    let resolved_count: i64 = conn
        .query_row(
            "SELECT COUNT(*) FROM child_reports_private WHERE UPPER(handling_status) LIKE '%SELESAI%'",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0);

    let total_programs: i64 = conn
        .query_row("SELECT COUNT(*) FROM campus_programs", [], |r| r.get(0))
        .unwrap_or(0);
    let free_programs_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM campus_programs WHERE is_free = 1", [], |r| r.get(0))
        .unwrap_or(0);
    let paid_programs_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM campus_programs WHERE is_free = 0", [], |r| r.get(0))
        .unwrap_or(0);
    let total_enrolled: i64 = conn
        .query_row("SELECT COALESCE(SUM(enrolled_count), 0) FROM campus_programs", [], |r| r.get(0))
        .unwrap_or(0);
    let estimated_revenue_idr: i64 = conn
        .query_row(
            "SELECT COALESCE(SUM(CASE WHEN is_free = 0 THEN price_idr * enrolled_count ELSE 0 END), 0) FROM campus_programs",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0);

    let total_donations: i64 = conn
        .query_row("SELECT COUNT(*) FROM campus_donations", [], |r| r.get(0))
        .unwrap_or(0);
    let total_collected_idr: i64 = conn
        .query_row("SELECT COALESCE(SUM(collected_idr), 0) FROM campus_donations", [], |r| r.get(0))
        .unwrap_or(0);
    let total_target_idr: i64 = conn
        .query_row("SELECT COALESCE(SUM(target_idr), 0) FROM campus_donations", [], |r| r.get(0))
        .unwrap_or(0);
    let total_donors: i64 = conn
        .query_row("SELECT COALESCE(SUM(donor_count), 0) FROM campus_donations", [], |r| r.get(0))
        .unwrap_or(0);

    let mut prog_stmt = conn
        .prepare(
            "SELECT id, title, kind, creator_name, university, category, is_free, price_idr, schedule_label, format, quota, enrolled_count, poster_url, meeting_link, description, status, created_at
             FROM campus_programs ORDER BY created_at DESC LIMIT 4",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let recent_programs: Vec<ProgramDto> = prog_stmt
        .query_map([], map_program_row)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut don_stmt = conn
        .prepare(
            "SELECT id, title, organizer, category, target_idr, collected_idr, donor_count, deadline_label, poster_url, payment_info, description, status, created_at
             FROM campus_donations ORDER BY created_at DESC LIMIT 4",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let recent_donations: Vec<DonationDto> = don_stmt
        .query_map([], map_donation_row)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut lvl_stmt = conn
        .prepare("SELECT education_level, COUNT(*) FROM youth_profile GROUP BY education_level ORDER BY COUNT(*) DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let level_breakdown: Vec<Value> = lvl_stmt
        .query_map([], |r| {
            Ok(json!({
                "level": r.get::<_, String>(0)?,
                "count": r.get::<_, i64>(1)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut rep_stmt = conn
        .prepare("SELECT handling_status, COUNT(*) FROM child_reports_private GROUP BY handling_status")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let report_status_breakdown: Vec<Value> = rep_stmt
        .query_map([], |r| {
            Ok(json!({
                "status": r.get::<_, String>(0)?,
                "count": r.get::<_, i64>(1)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut reg_stmt = conn
        .prepare("SELECT region_name, COUNT(*) FROM child_reports_private GROUP BY region_name ORDER BY COUNT(*) DESC LIMIT 6")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let report_region_breakdown: Vec<Value> = reg_stmt
        .query_map([], |r| {
            Ok(json!({
                "region": r.get::<_, String>(0)?,
                "count": r.get::<_, i64>(1)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut top_stmt = conn
        .prepare("SELECT display_name, xp, coins, map_level, education_level FROM youth_profile ORDER BY xp DESC LIMIT 6")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let top_students: Vec<Value> = top_stmt
        .query_map([], |r| {
            Ok(json!({
                "name": r.get::<_, String>(0)?,
                "xp": r.get::<_, i64>(1)?,
                "coins": r.get::<_, i64>(2)?,
                "mapLevel": r.get::<_, i64>(3)?,
                "educationLevel": r.get::<_, String>(4)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let total_materials: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_materials", [], |r| r.get(0))
        .unwrap_or(0);
    let total_questions: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_questions", [], |r| r.get(0))
        .unwrap_or(0);
    let total_bem_locations: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_bem_locations WHERE is_active = 1", [], |r| r.get(0))
        .unwrap_or(0);

    let mut rrep_stmt = conn
        .prepare("SELECT reference_code, region_name, sub_type, handling_status FROM child_reports_private ORDER BY created_at DESC LIMIT 5")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let recent_reports: Vec<Value> = rrep_stmt
        .query_map([], |r| {
            Ok(json!({
                "referenceCode": r.get::<_, String>(0)?,
                "regionName": r.get::<_, String>(1)?,
                "subType": r.get::<_, String>(2)?,
                "handlingStatus": r.get::<_, String>(3)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    Ok(Json(json!({
        "ok": true,
        "data": {
            "totalStudents": total_students,
            "totalReports": total_reports,
            "totalComps": total_comps,
            "totalComms": total_comms,
            "escalatedCount": escalated_count,
            "resolvedCount": resolved_count,
            "totalPrograms": total_programs,
            "freeProgramsCount": free_programs_count,
            "paidProgramsCount": paid_programs_count,
            "totalEnrolled": total_enrolled,
            "estimatedRevenueIdr": estimated_revenue_idr,
            "totalDonations": total_donations,
            "totalCollectedIdr": total_collected_idr,
            "totalTargetIdr": total_target_idr,
            "totalDonors": total_donors,
            "totalMaterials": total_materials,
            "totalQuestions": total_questions,
            "totalBemLocations": total_bem_locations,
            "recentPrograms": recent_programs,
            "recentDonations": recent_donations,
            "recentReports": recent_reports,
            "levelBreakdown": level_breakdown,
            "reportStatusBreakdown": report_status_breakdown,
            "reportRegionBreakdown": report_region_breakdown,
            "topStudents": top_students
        }
    })))
}

async fn get_child_reports(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, reference_code, region_name, sub_type, reporter_role, location_area, COALESCE(encrypted_chronology, ''), handling_status, created_at
             FROM child_reports_private ORDER BY created_at DESC",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    let rows = stmt
        .query_map([], |row| {
            let enc: String = row.get::<_, Option<String>>(6)?.unwrap_or_default();
            let chronology = enc
                .strip_prefix("AES256_BLURRED:")
                .and_then(|encoded| BASE64.decode(encoded.as_bytes()).ok())
                .and_then(|bytes| String::from_utf8(bytes).ok())
                .unwrap_or_else(|| "Isi laporan lama tidak tersedia di pratinjau.".to_string());
            Ok(ChildReportDto {
                id: row.get(0)?,
                reference_code: row.get(1)?,
                region_name: row.get(2)?,
                sub_type: row.get(3)?,
                reporter_role: row.get(4)?,
                location_area: row.get(5)?,
                chronology,
                handling_status: row.get(7)?,
                created_at: row.get::<_, Option<String>>(8)?.unwrap_or_default(),
            })
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    let mut list = Vec::new();
    for item in rows.flatten() {
        list.push(item);
    }
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn patch_child_report(
    State(state): State<AppState>,
    Path(ref_code): Path<String>,
    Json(body): Json<PatchReportBody>,
) -> Result<Json<Value>, StatusCode> {
    if !matches!(
        body.handling_status.as_str(),
        "SEDANG_DIDAMPINGI_BEM"
            | "ESKALASI_UPTD_PPA"
            | "ESKALASI_KEPOLISIAN"
            | "SELESAI_TERTANGANI"
    ) {
        return Err(StatusCode::BAD_REQUEST);
    }
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute(
        "UPDATE child_reports_private SET handling_status = ?1 WHERE reference_code = ?2",
        params![body.handling_status, ref_code],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "reports_updated");

    Ok(Json(json!({
        "ok": true,
        "referenceCode": ref_code,
        "handlingStatus": body.handling_status
    })))
}

async fn get_competitions(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, title, organizer, category, level, deadline_label, prize_summary, description, requirements_text, url, COALESCE(poster_url, '')
             FROM youth_competitions",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    let rows = stmt
        .query_map([], |row| {
            Ok(CompetitionDto {
                id: row.get(0)?,
                title: row.get(1)?,
                organizer: row.get(2)?,
                category: row.get(3)?,
                level: row.get(4)?,
                deadline_label: row.get(5)?,
                prize_summary: row.get(6)?,
                description: row.get(7)?,
                requirements_text: row.get::<_, Option<String>>(8)?.unwrap_or_default(),
                url: row.get::<_, Option<String>>(9)?.unwrap_or_default(),
                poster_url: row.get::<_, Option<String>>(10)?.unwrap_or_default(),
            })
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    let mut list = Vec::new();
    for item in rows.flatten() {
        list.push(item);
    }
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_competition(
    State(state): State<AppState>,
    Json(body): Json<CreateCompetitionBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = body
        .id
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| format!("comp-{}", std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_millis()));

    conn.execute(
        "INSERT OR REPLACE INTO youth_competitions
         (id, title, organizer, category, level, deadline_label, prize_summary, is_free, description, timeline_text, requirements_text, prep_tips_text, url, poster_url)
         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, 1, ?8, ?9, ?10, ?11, ?12, ?13)",
        params![
            id,
            body.title,
            body.organizer,
            body.category.unwrap_or_else(|| "Sains & Logika".to_string()),
            body.level.unwrap_or_else(|| "SMA".to_string()),
            body.deadline_label.clone().unwrap_or_else(|| "Mei 2026".to_string()),
            body.prize_summary.unwrap_or_else(|| "Beasiswa & Sertifikat".to_string()),
            body.description.unwrap_or_default(),
            body.timeline_text.or(body.deadline_label).unwrap_or_else(|| "Segera dibuka".to_string()),
            body.requirements_text.unwrap_or_else(|| "Pelajar aktif".to_string()),
            body.prep_tips_text.unwrap_or_else(|| "Latihan soal di Ranu".to_string()),
            body.url.unwrap_or_else(|| "https://pusatprestasinasional.kemdikbud.go.id/".to_string()),
            body.poster_url.unwrap_or_default()
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "competitions_updated");

    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn delete_competition(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM youth_competitions WHERE id = ?1", params![id])
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "competitions_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn get_users(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, display_name, education_level, major_track, city, nearest_bem, xp, coins, streak_days, map_level
             FROM youth_profile ORDER BY xp DESC LIMIT 100",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    let rows = stmt
        .query_map([], |row| {
            Ok(StudentDto {
                id: row.get(0)?,
                display_name: row.get(1)?,
                education_level: row.get(2)?,
                major_track: row.get(3)?,
                city: row.get(4)?,
                nearest_bem: row.get(5)?,
                xp: row.get(6)?,
                coins: row.get(7)?,
                streak_days: row.get(8)?,
                map_level: row.get(9)?,
            })
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    let mut list = Vec::new();
    for item in rows.flatten() {
        list.push(item);
    }
    Ok(Json(json!({ "ok": true, "data": list })))
}

fn map_program_row(row: &rusqlite::Row<'_>) -> rusqlite::Result<ProgramDto> {
    Ok(ProgramDto {
        id: row.get(0)?,
        title: row.get(1)?,
        kind: row.get(2)?,
        creator_name: row.get(3)?,
        university: row.get(4)?,
        category: row.get(5)?,
        is_free: row.get::<_, i64>(6)? != 0,
        price_idr: row.get(7)?,
        schedule_label: row.get(8)?,
        format: row.get(9)?,
        quota: row.get(10)?,
        enrolled_count: row.get(11)?,
        poster_url: row.get::<_, Option<String>>(12)?.unwrap_or_default(),
        meeting_link: row.get::<_, Option<String>>(13)?.unwrap_or_default(),
        description: row.get::<_, Option<String>>(14)?.unwrap_or_default(),
        status: row.get(15)?,
        created_at: row.get::<_, Option<String>>(16)?.unwrap_or_default(),
    })
}

fn map_donation_row(row: &rusqlite::Row<'_>) -> rusqlite::Result<DonationDto> {
    Ok(DonationDto {
        id: row.get(0)?,
        title: row.get(1)?,
        organizer: row.get(2)?,
        category: row.get(3)?,
        target_idr: row.get(4)?,
        collected_idr: row.get(5)?,
        donor_count: row.get(6)?,
        deadline_label: row.get(7)?,
        poster_url: row.get::<_, Option<String>>(8)?.unwrap_or_default(),
        payment_info: row.get::<_, Option<String>>(9)?.unwrap_or_default(),
        description: row.get::<_, Option<String>>(10)?.unwrap_or_default(),
        status: row.get(11)?,
        created_at: row.get::<_, Option<String>>(12)?.unwrap_or_default(),
    })
}

async fn get_programs(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, title, kind, creator_name, university, category, is_free, price_idr, schedule_label, format, quota, enrolled_count, poster_url, meeting_link, description, status, created_at
             FROM campus_programs ORDER BY created_at DESC",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<ProgramDto> = stmt
        .query_map([], map_program_row)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_program(
    State(state): State<AppState>,
    Json(body): Json<CreateProgramBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = body.id.filter(|s| !s.trim().is_empty()).unwrap_or_else(|| {
        format!(
            "prog-{}",
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .unwrap_or_default()
                .as_millis()
        )
    });
    let price = if body.is_free { 0 } else { body.price_idr.unwrap_or(25000).max(0) };
    let quota = body.quota.unwrap_or(100).max(1);
    conn.execute(
        "INSERT OR REPLACE INTO campus_programs
         (id, title, kind, creator_name, university, category, is_free, price_idr, schedule_label, format, quota, enrolled_count, poster_url, meeting_link, description, status, created_at)
         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, COALESCE((SELECT enrolled_count FROM campus_programs WHERE id = ?1), 0), ?12, ?13, ?14, 'Aktif', COALESCE((SELECT created_at FROM campus_programs WHERE id = ?1), datetime('now')))",
        params![
            id,
            body.title,
            body.kind,
            body.creator_name,
            body.university,
            body.category.unwrap_or_else(|| "Teknologi & AI".to_string()),
            if body.is_free { 1 } else { 0 },
            price,
            body.schedule_label.unwrap_or_else(|| "Sabtu, 19:00 WIB".to_string()),
            body.format.unwrap_or_else(|| "Online Zoom".to_string()),
            quota,
            body.poster_url.unwrap_or_default(),
            body.meeting_link.unwrap_or_else(|| "https://ranu.id/daftar".to_string()),
            body.description.unwrap_or_default(),
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "programs_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn enroll_program(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    conn.execute(
        "UPDATE campus_programs
         SET enrolled_count = CASE WHEN enrolled_count < quota THEN enrolled_count + 1 ELSE enrolled_count END,
             status = CASE WHEN enrolled_count + 1 >= quota THEN 'Penuh' ELSE 'Aktif' END
         WHERE id = ?1",
        params![id],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "programs_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn delete_program(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM campus_programs WHERE id = ?1", params![id])
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "programs_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn get_donations(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, title, organizer, category, target_idr, collected_idr, donor_count, deadline_label, poster_url, payment_info, description, status, created_at
             FROM campus_donations ORDER BY created_at DESC",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<DonationDto> = stmt
        .query_map([], map_donation_row)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_donation(
    State(state): State<AppState>,
    Json(body): Json<CreateDonationBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = body.id.filter(|s| !s.trim().is_empty()).unwrap_or_else(|| {
        format!(
            "don-{}",
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .unwrap_or_default()
                .as_millis()
        )
    });
    conn.execute(
        "INSERT OR REPLACE INTO campus_donations
         (id, title, organizer, category, target_idr, collected_idr, donor_count, deadline_label, poster_url, payment_info, description, status, created_at)
         VALUES (?1, ?2, ?3, ?4, ?5, COALESCE((SELECT collected_idr FROM campus_donations WHERE id = ?1), 0), COALESCE((SELECT donor_count FROM campus_donations WHERE id = ?1), 0), ?6, ?7, ?8, ?9, 'Aktif', COALESCE((SELECT created_at FROM campus_donations WHERE id = ?1), datetime('now')))",
        params![
            id,
            body.title,
            body.organizer,
            body.category.unwrap_or_else(|| "Beasiswa Pelajar".to_string()),
            body.target_idr.max(100000),
            body.deadline_label.unwrap_or_else(|| "30 Hari Lagi".to_string()),
            body.poster_url.unwrap_or_default(),
            body.payment_info.unwrap_or_else(|| "QRIS BEM Peduli · BCA 8810-2231-90".to_string()),
            body.description.unwrap_or_default(),
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "donations_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn contribute_donation(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<ContributeDonationBody>,
) -> Result<Json<Value>, StatusCode> {
    if body.amount_idr < 1000 {
        return Err(StatusCode::BAD_REQUEST);
    }
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let amount = body.amount_idr;
    let affected = conn.execute(
        "UPDATE campus_donations
         SET collected_idr = collected_idr + ?1,
             donor_count = donor_count + 1,
             status = CASE WHEN collected_idr + ?1 >= target_idr THEN 'Tercapai' ELSE 'Aktif' END
         WHERE id = ?2",
        params![amount, id],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "donations_updated");
    Ok(Json(json!({ "ok": true, "addedIdr": amount })))
}

async fn delete_donation(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM campus_donations WHERE id = ?1", params![id])
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "donations_updated");
    Ok(Json(json!({ "ok": true })))
}

fn init_campus_tables(conn: &Connection) {
    let _ = conn.execute_batch(
        "
        CREATE TABLE IF NOT EXISTS app_system_config (
            id TEXT PRIMARY KEY,
            config_json TEXT NOT NULL,
            updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        CREATE TABLE IF NOT EXISTS campus_programs (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            kind TEXT NOT NULL,
            creator_name TEXT NOT NULL,
            university TEXT NOT NULL,
            category TEXT NOT NULL,
            is_free INTEGER NOT NULL DEFAULT 1,
            price_idr INTEGER NOT NULL DEFAULT 0,
            schedule_label TEXT NOT NULL,
            format TEXT NOT NULL,
            quota INTEGER NOT NULL DEFAULT 100,
            enrolled_count INTEGER NOT NULL DEFAULT 0,
            poster_url TEXT DEFAULT '',
            meeting_link TEXT DEFAULT '',
            description TEXT DEFAULT '',
            status TEXT NOT NULL DEFAULT 'Aktif',
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        CREATE TABLE IF NOT EXISTS campus_donations (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            organizer TEXT NOT NULL,
            category TEXT NOT NULL,
            target_idr INTEGER NOT NULL,
            collected_idr INTEGER NOT NULL DEFAULT 0,
            donor_count INTEGER NOT NULL DEFAULT 0,
            deadline_label TEXT NOT NULL,
            poster_url TEXT DEFAULT '',
            payment_info TEXT DEFAULT '',
            description TEXT DEFAULT '',
            status TEXT NOT NULL DEFAULT 'Aktif',
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        ",
    );

    let prog_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM campus_programs", [], |r| r.get(0))
        .unwrap_or(0);
    if prog_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO campus_programs (id, title, kind, creator_name, university, category, is_free, price_idr, schedule_label, format, quota, enrolled_count, poster_url, meeting_link, description, status, created_at) VALUES
            ('prog-1', 'Bootcamp Intensif UTBK & Python Dasar untuk Pelajar SMA', 'kelas', 'Raka Pratama (Teknik Informatika)', 'Institut Teknologi Bandung', 'Teknologi & AI', 0, 49000, 'Setiap Sabtu · 19:00 WIB', 'Video + Live Mentoring', 120, 84, '', 'https://ranu.id/kelas/python-utbk', 'Kelas praktek logika pemrograman & penalaran kuantitatif langsung dibimbing mahasiswa ITB.', 'Aktif', datetime('now', '-3 days')),
            ('prog-2', 'Seminar Nasional Gratis: Anti-Bullying & Keamanan Digital Pelajar', 'seminar', 'BEM KM UGM · Divisi Advokasi', 'Universitas Gadjah Mada', 'Advokasi & Mental Health', 1, 0, 'Minggu, 20 Apr · 10:00 WIB', 'Online Zoom', 500, 342, '', 'https://ranu.id/seminar/ruang-aman', 'Seminar terbuka gratis untuk siswa SMP/SMA & guru tentang cara melapor perundungan secara aman.', 'Aktif', datetime('now', '-2 days')),
            ('prog-3', 'Bedah Beasiswa Kampus & IELTS Speaking Hack', 'seminar', 'Nadia Kusuma (Awardee IISMA)', 'Universitas Indonesia', 'Karir & Beasiswa', 0, 25000, 'Jumat, 25 Apr · 19:30 WIB', 'Online Zoom', 200, 147, '', 'https://ranu.id/seminar/ielts-iisma', 'Strategi esai beasiswa S1 dalam/luar negeri dan simulasi wawancara bahasa Inggris.', 'Aktif', datetime('now', '-1 days')),
            ('prog-4', 'Kelas Klinik Karya Tulis Ilmiah & Lomba Essay Mahasiswa-Siswa', 'kelas', 'UKM Penalaran ITS', 'Institut Teknologi Sepuluh Nopember', 'Riset & Karya', 1, 0, 'Rabu, 30 Apr · 16:00 WIB', 'Hybrid Kampus', 150, 96, '', 'https://ranu.id/kelas/kti-gratis', 'Gratis untuk pelajar SMA & mahasiswa baru yang ingin tembus finalis KTI & LKTI nasional.', 'Aktif', datetime('now'));
            ",
        );
    }

    let don_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM campus_donations", [], |r| r.get(0))
        .unwrap_or(0);
    if don_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO campus_donations (id, title, organizer, category, target_idr, collected_idr, donor_count, deadline_label, poster_url, payment_info, description, status, created_at) VALUES
            ('don-1', 'Beasiswa Kuota & Paket Belajar Pelajar Daerah 3T', 'BEM UI Peduli Pendidikan', 'Beasiswa Pelajar', 25000000, 16750000, 142, '18 Hari Lagi', '', 'QRIS BEM UI · Mandiri 157-00-998123-4', 'Menyalurkan paket kuota belajar dan modul ujian untuk 200 siswa SMP/SMA di wilayah terpencil.', 'Aktif', datetime('now', '-4 days')),
            ('don-2', 'Dana Pendampingan Psikolog & Advokasi Korban Perundungan', 'Koalisi BEM Ruang Aman Nasional', 'Advokasi & Ruang Aman', 15000000, 11400000, 89, '12 Hari Lagi', '', 'QRIS Ranu Aman · BCA 5420-1189-02', 'Biaya konseling psikolog anak dan bantuan hukum gratis untuk laporan Ruang Aman terverifikasi.', 'Aktif', datetime('now', '-2 days')),
            ('don-3', 'Dukungan Riset Robotika & Alat Peraga Sains Siswa SMK', 'Himpunan Mahasiswa Elektro ITB', 'Riset & Karya Mahasiswa', 12000000, 6200000, 54, '25 Hari Lagi', '', 'QRIS HME ITB · BNI 0912-4451-88', 'Pengadaan kit mikrokontroler open-source untuk sekolah binaan mahasiswa di Jawa Barat.', 'Aktif', datetime('now', '-1 days'));
            ",
        );
    }
    let _ = conn.execute_batch(
        "
        CREATE TABLE IF NOT EXISTS app_materials (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            tag TEXT NOT NULL,
            education_level TEXT NOT NULL,
            major_track TEXT NOT NULL,
            description TEXT DEFAULT '',
            is_coming_soon INTEGER NOT NULL DEFAULT 0,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        CREATE TABLE IF NOT EXISTS app_questions (
            id TEXT PRIMARY KEY,
            mode TEXT NOT NULL,
            education_level TEXT NOT NULL,
            major_track TEXT NOT NULL,
            prompt TEXT NOT NULL,
            hint TEXT DEFAULT '',
            options_json TEXT NOT NULL,
            correct_index INTEGER NOT NULL DEFAULT 0,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        CREATE TABLE IF NOT EXISTS app_bem_locations (
            id TEXT PRIMARY KEY,
            province TEXT NOT NULL,
            city TEXT NOT NULL,
            bem_name TEXT NOT NULL,
            contact_info TEXT DEFAULT '',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        CREATE TABLE IF NOT EXISTS app_api_keys (
            id TEXT PRIMARY KEY,
            provider TEXT NOT NULL,
            base_url TEXT NOT NULL,
            model_name TEXT NOT NULL,
            api_key_value TEXT NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        CREATE TABLE IF NOT EXISTS app_ads (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            subtitle TEXT DEFAULT '',
            badge TEXT DEFAULT 'PROMO',
            poster_url TEXT DEFAULT '',
            target_url TEXT DEFAULT '',
            cta_label TEXT DEFAULT 'Lihat Detail',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );
        ",
    );

    let ads_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_ads", [], |r| r.get(0))
        .unwrap_or(0);
    if ads_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO app_ads (id, title, subtitle, badge, poster_url, target_url, cta_label, is_active) VALUES
            ('ad-1', 'Bootcamp Coding & UTBK Mahasiswa ITB', 'Kelas intensif akhir pekan bersama mentor kampus terkurasi.', 'FEATURED', '', 'https://ranu.id/kelas/python-utbk', 'Daftar Kelas', 1),
            ('ad-2', 'Olimpiade Sains & English Nasional 2026', 'Pendaftaran dibuka hingga Mei. Gratis sertifikat & beasiswa!', 'INFO LOMBA', '', 'https://pusatprestasinasional.kemdikbud.go.id/', 'Cek Poster', 1);
            ",
        );
    }

    let mat_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_materials", [], |r| r.get(0))
        .unwrap_or(0);
    if mat_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO app_materials (id, title, tag, education_level, major_track, description, is_coming_soon) VALUES
            ('mat-1', 'Logika & Pemrograman Python Dasar', 'Modul Interaktif', 'SMA', 'IPA (Sains)', 'Dasar algoritma, variabel, perulangan, dan latihan soal logika.', 0),
            ('mat-2', 'English Speaking & Grammar Booster', 'Latihan Aktif', 'SMP', 'Umum', 'Latihan percakapan sehari-hari dan tenses penting untuk SMP.', 0),
            ('mat-3', 'Persiapan Intensif UTBK Penalaran Kuantitatif', 'Bank Materi', 'SMA', 'Umum', 'Rangkuman rumus cepat dan strategi manajemen waktu ujian.', 0),
            ('mat-4', 'Video Course Kalkulus & Aljabar Linear', 'Coming Soon', 'Kuliah', 'Informatika & AI', 'Serial video pembelajaran interaktif bersama dosen & asisten lab.', 1);
            ",
        );
    }

    let q_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_questions", [], |r| r.get(0))
        .unwrap_or(0);
    if q_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO app_questions (id, mode, education_level, major_track, prompt, hint, options_json, correct_index) VALUES
            ('q-1', 'skill_english', 'SMP', 'Umum', 'She ___ to the library every afternoon after school.', 'Perhatikan subjek tunggal (She) dan kata keterangan rutin (every afternoon).', '[\"go\",\"goes\",\"going\",\"went\"]', 1),
            ('q-2', 'exam_uts', 'SMA', 'IPA (Sains)', 'Jika f(x) = 2x + 3 dan g(x) = x - 1, maka nilai (f o g)(4) adalah...', 'Hitung g(4) terlebih dahulu lalu masukkan ke f(x).', '[\"7\",\"9\",\"11\",\"13\"]', 1),
            ('q-3', 'skill_major', 'Kuliah', 'Informatika & AI', 'Struktur data yang menggunakan prinsip LIFO (Last In First Out) adalah...', 'Bayangkan tumpukan piring.', '[\"Queue\",\"Stack\",\"Linked List\",\"Hash Map\"]', 1);
            ",
        );
    }

    let bem_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_bem_locations", [], |r| r.get(0))
        .unwrap_or(0);
    if bem_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO app_bem_locations (id, province, city, bem_name, contact_info, is_active) VALUES
            ('bem-1', 'Jawa Barat', 'Kota Bandung', 'BEM KM ITB / Unpad (Bandung)', 'advokasi@bem-bandung.id · 0812-2200-112', 1),
            ('bem-2', 'DKI Jakarta', 'Jakarta / Depok', 'BEM UI / UNJ (Jabodetabek)', 'ruangaman@bemui.id · 0811-9988-221', 1),
            ('bem-3', 'DI Yogyakarta', 'DI Yogyakarta', 'BEM KM UGM / UNY (Yogyakarta)', 'advokasi@bemkm.ugm.ac.id · 0813-4411-778', 1),
            ('bem-4', 'Jawa Timur', 'Kota Surabaya', 'BEM ITS / Unair (Surabaya)', 'peduli@bem-surabaya.id · 0812-7766-554', 1);
            ",
        );
    }

    let key_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_api_keys", [], |r| r.get(0))
        .unwrap_or(0);
    if key_count == 0 {
        let _ = conn.execute_batch(
            "
            INSERT INTO app_api_keys (id, provider, base_url, model_name, api_key_value, is_active) VALUES
            ('key-1', 'Nutaraline AI Vision', 'https://nutaraline.co.uk/v1', 'nemotron-3.5-super-vl', 'ENV:NUTARALINE_API_KEY', 1);
            ",
        );
    }

    let cfg_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM app_system_config WHERE id = 'global'", [], |r| r.get(0))
        .unwrap_or(0);
    if cfg_count == 0 {
        let default_cfg = default_system_config().to_string();
        let _ = conn.execute(
            "INSERT INTO app_system_config (id, config_json, updated_at) VALUES ('global', ?1, datetime('now'))",
            params![default_cfg],
        );
    }
}

fn default_system_config() -> Value {
    json!({
        "maintenanceMode": false,
        "maintenanceMessage": "Ranu sedang pemeliharaan sistem terjadwal. Kembali sebentar lagi!",
        "xpMultiplier": 1,
        "dailyCoinBonus": 20,
        "announcementEnabled": true,
        "announcementBadge": "BARU",
        "announcementTitle": "Kelas, Seminar & Info Lomba Mahasiswa Dibuka!",
        "announcementBody": "Ikuti seminar gratis BEM, bootcamp pelajar, dan kompetisi resmi di Ranu.",
        "features": {
            "aiBuddyVision": true,
            "mindMapAi": true,
            "learningMap": true,
            "arenaGame": true,
            "competitions": true,
            "friendsRadar": true,
            "safeSpace": true,
            "studyTools": true,
            "campusMarketplace": true
        }
    })
}

fn load_system_config_value(conn: &Connection) -> Value {
    let raw: Option<String> = conn
        .query_row(
            "SELECT config_json FROM app_system_config WHERE id = 'global'",
            [],
            |r| r.get(0),
        )
        .ok();
    raw.and_then(|s| serde_json::from_str::<Value>(&s).ok())
        .unwrap_or_else(default_system_config)
}

async fn get_system_config(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let cfg = load_system_config_value(&conn);
    Ok(Json(json!({ "ok": true, "data": cfg })))
}

async fn put_system_config(
    State(state): State<AppState>,
    Json(body): Json<Value>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    conn.execute(
        "INSERT OR REPLACE INTO app_system_config (id, config_json, updated_at) VALUES ('global', ?1, datetime('now'))",
        params![body.to_string()],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "system_config_updated");
    Ok(Json(json!({ "ok": true, "data": body })))
}

async fn get_public_feed(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let cfg = load_system_config_value(&conn);

    let mut prog_stmt = conn
        .prepare(
            "SELECT id, title, kind, creator_name, university, category, is_free, price_idr, schedule_label, format, quota, enrolled_count, poster_url, meeting_link, description, status, created_at
             FROM campus_programs ORDER BY created_at DESC",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let programs: Vec<ProgramDto> = prog_stmt
        .query_map([], map_program_row)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut don_stmt = conn
        .prepare(
            "SELECT id, title, organizer, category, target_idr, collected_idr, donor_count, deadline_label, poster_url, payment_info, description, status, created_at
             FROM campus_donations ORDER BY created_at DESC",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let donations: Vec<DonationDto> = don_stmt
        .query_map([], map_donation_row)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut mat_stmt = conn
        .prepare("SELECT id, title, tag, education_level, major_track, description, is_coming_soon FROM app_materials ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let materials: Vec<Value> = mat_stmt
        .query_map([], |r| {
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "title": r.get::<_, String>(1)?,
                "tag": r.get::<_, String>(2)?,
                "educationLevel": r.get::<_, String>(3)?,
                "majorTrack": r.get::<_, String>(4)?,
                "description": r.get::<_, String>(5)?,
                "isComingSoon": r.get::<_, i64>(6)? != 0
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut q_stmt = conn
        .prepare("SELECT id, mode, education_level, major_track, prompt, hint, options_json, correct_index FROM app_questions ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let questions: Vec<Value> = q_stmt
        .query_map([], |r| {
            let opts_raw: String = r.get(6)?;
            let opts: Value = serde_json::from_str(&opts_raw).unwrap_or_else(|_| json!([]));
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "mode": r.get::<_, String>(1)?,
                "educationLevel": r.get::<_, String>(2)?,
                "majorTrack": r.get::<_, String>(3)?,
                "prompt": r.get::<_, String>(4)?,
                "hint": r.get::<_, String>(5)?,
                "options": opts,
                "correctIndex": r.get::<_, i64>(7)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut bem_stmt = conn
        .prepare("SELECT id, province, city, bem_name, contact_info FROM app_bem_locations WHERE is_active = 1 ORDER BY province ASC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let bem_locations: Vec<Value> = bem_stmt
        .query_map([], |r| {
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "province": r.get::<_, String>(1)?,
                "city": r.get::<_, String>(2)?,
                "bemName": r.get::<_, String>(3)?,
                "contactInfo": r.get::<_, String>(4)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    let mut ads_stmt = conn
        .prepare("SELECT id, title, subtitle, badge, poster_url, target_url, cta_label FROM app_ads WHERE is_active = 1 ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let ads: Vec<Value> = ads_stmt
        .query_map([], |r| {
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "title": r.get::<_, String>(1)?,
                "subtitle": r.get::<_, String>(2)?,
                "badge": r.get::<_, String>(3)?,
                "posterUrl": r.get::<_, String>(4)?,
                "targetUrl": r.get::<_, String>(5)?,
                "ctaLabel": r.get::<_, String>(6)?
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();

    Ok(Json(json!({
        "ok": true,
        "data": {
            "systemConfig": cfg,
            "programs": programs,
            "donations": donations,
            "materials": materials,
            "questions": questions,
            "bemLocations": bem_locations,
            "ads": ads
        }
    })))
}

async fn patch_user(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<PatchUserBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute(
        "UPDATE youth_profile SET
            xp = COALESCE(?1, xp),
            coins = COALESCE(?2, coins),
            streak_days = COALESCE(?3, streak_days),
            map_level = COALESCE(?4, map_level),
            education_level = COALESCE(?5, education_level),
            major_track = COALESCE(?6, major_track),
            nearest_bem = COALESCE(?7, nearest_bem),
            updated_at = datetime('now')
         WHERE id = ?8",
        params![
            body.xp,
            body.coins,
            body.streak_days,
            body.map_level,
            body.education_level,
            body.major_track,
            body.nearest_bem,
            id
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "users_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn get_communities(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, name, topic, level_tag, city, member_count, schedule_label, description, created_by, created_at
             FROM youth_communities ORDER BY created_at DESC",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<CommunityDto> = stmt
        .query_map([], |row| {
            Ok(CommunityDto {
                id: row.get(0)?,
                name: row.get(1)?,
                topic: row.get(2)?,
                level_tag: row.get(3)?,
                city: row.get(4)?,
                member_count: row.get(5)?,
                schedule_label: row.get(6)?,
                description: row.get(7)?,
                created_by: row.get(8)?,
                created_at: row.get(9)?,
            })
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_community(
    State(state): State<AppState>,
    Json(body): Json<CreateCommunityBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = format!(
        "comm-{}",
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .unwrap_or_default()
            .as_millis()
    );
    conn.execute(
        "INSERT INTO youth_communities (id, name, topic, level_tag, city, member_count, schedule_label, description, created_by, created_at)
         VALUES (?1, ?2, ?3, ?4, ?5, 1, ?6, ?7, 'Portal Admin / BEM', datetime('now'))",
        params![
            id,
            body.name,
            body.topic,
            body.level_tag,
            body.city,
            body.schedule_label.unwrap_or_else(|| "Setiap Akhir Pekan".to_string()),
            body.description.unwrap_or_default(),
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "communities_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn delete_community(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM youth_communities WHERE id = ?1", params![id])
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 {
        return Err(StatusCode::NOT_FOUND);
    }
    notify(&state, "communities_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn get_ai_logs(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare(
            "SELECT id, region_name, action, summary, detail_reason, iteration, created_at
             FROM ai_logs ORDER BY created_at DESC LIMIT 60",
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<AiLogDto> = stmt
        .query_map([], |row| {
            Ok(AiLogDto {
                id: row.get(0)?,
                region_name: row.get(1)?,
                action: row.get(2)?,
                summary: row.get(3)?,
                detail_reason: row.get(4)?,
                iteration: row.get(5)?,
                created_at: row.get(6)?,
            })
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateMaterialBody {
    title: String,
    tag: String,
    education_level: String,
    major_track: String,
    description: Option<String>,
    is_coming_soon: Option<bool>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateQuestionBody {
    mode: String,
    education_level: String,
    major_track: String,
    prompt: String,
    hint: Option<String>,
    options: Vec<String>,
    correct_index: i64,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateBemBody {
    province: String,
    city: String,
    bem_name: String,
    contact_info: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateApiKeyBody {
    provider: String,
    base_url: String,
    model_name: String,
    api_key_value: String,
}

fn new_id(prefix: &str) -> String {
    format!(
        "{}-{}",
        prefix,
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .unwrap_or_default()
            .as_millis()
    )
}

fn mask_secret(s: &str) -> String {
    if s.starts_with("ENV:") || s.len() <= 10 {
        return s.to_string();
    }
    format!("{}•••••{}", &s[..6], &s[s.len() - 4..])
}

async fn get_materials(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare("SELECT id, title, tag, education_level, major_track, description, is_coming_soon, created_at FROM app_materials ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<Value> = stmt
        .query_map([], |r| {
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "title": r.get::<_, String>(1)?,
                "tag": r.get::<_, String>(2)?,
                "educationLevel": r.get::<_, String>(3)?,
                "majorTrack": r.get::<_, String>(4)?,
                "description": r.get::<_, String>(5)?,
                "isComingSoon": r.get::<_, i64>(6)? != 0,
                "createdAt": r.get::<_, Option<String>>(7)?.unwrap_or_default()
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_material(
    State(state): State<AppState>,
    Json(body): Json<CreateMaterialBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = new_id("mat");
    conn.execute(
        "INSERT INTO app_materials (id, title, tag, education_level, major_track, description, is_coming_soon) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
        params![
            id,
            body.title,
            body.tag,
            body.education_level,
            body.major_track,
            body.description.unwrap_or_default(),
            if body.is_coming_soon.unwrap_or(false) { 1 } else { 0 }
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "materials_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn patch_material(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<CreateMaterialBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn
        .execute(
            "UPDATE app_materials SET title = ?1, tag = ?2, education_level = ?3, major_track = ?4, description = ?5, is_coming_soon = ?6 WHERE id = ?7",
            params![
                body.title,
                body.tag,
                body.education_level,
                body.major_track,
                body.description.unwrap_or_default(),
                if body.is_coming_soon.unwrap_or(false) { 1 } else { 0 },
                id
            ],
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "materials_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn delete_material(State(state): State<AppState>, Path(id): Path<String>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM app_materials WHERE id = ?1", params![id]).map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "materials_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn get_questions(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare("SELECT id, mode, education_level, major_track, prompt, hint, options_json, correct_index, created_at FROM app_questions ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<Value> = stmt
        .query_map([], |r| {
            let opts_raw: String = r.get(6)?;
            let opts: Value = serde_json::from_str(&opts_raw).unwrap_or_else(|_| json!([]));
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "mode": r.get::<_, String>(1)?,
                "educationLevel": r.get::<_, String>(2)?,
                "majorTrack": r.get::<_, String>(3)?,
                "prompt": r.get::<_, String>(4)?,
                "hint": r.get::<_, String>(5)?,
                "options": opts,
                "correctIndex": r.get::<_, i64>(7)?,
                "createdAt": r.get::<_, Option<String>>(8)?.unwrap_or_default()
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_question(
    State(state): State<AppState>,
    Json(body): Json<CreateQuestionBody>,
) -> Result<Json<Value>, StatusCode> {
    if body.options.len() < 2 {
        return Err(StatusCode::BAD_REQUEST);
    }
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = new_id("q");
    let opts_json = serde_json::to_string(&body.options).unwrap_or_else(|_| "[]".to_string());
    conn.execute(
        "INSERT INTO app_questions (id, mode, education_level, major_track, prompt, hint, options_json, correct_index) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
        params![
            id,
            body.mode,
            body.education_level,
            body.major_track,
            body.prompt,
            body.hint.unwrap_or_default(),
            opts_json,
            body.correct_index.max(0)
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "questions_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

async fn patch_question(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<CreateQuestionBody>,
) -> Result<Json<Value>, StatusCode> {
    if body.options.len() < 2 {
        return Err(StatusCode::BAD_REQUEST);
    }
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let opts_json = serde_json::to_string(&body.options).unwrap_or_else(|_| "[]".to_string());
    let affected = conn
        .execute(
            "UPDATE app_questions SET mode = ?1, education_level = ?2, major_track = ?3, prompt = ?4, hint = ?5, options_json = ?6, correct_index = ?7 WHERE id = ?8",
            params![
                body.mode,
                body.education_level,
                body.major_track,
                body.prompt,
                body.hint.unwrap_or_default(),
                opts_json,
                body.correct_index.max(0),
                id
            ],
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "questions_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn delete_question(State(state): State<AppState>, Path(id): Path<String>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM app_questions WHERE id = ?1", params![id]).map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "questions_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn get_bem_locations(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare("SELECT id, province, city, bem_name, contact_info, is_active FROM app_bem_locations ORDER BY province ASC, city ASC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<Value> = stmt
        .query_map([], |r| {
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "province": r.get::<_, String>(1)?,
                "city": r.get::<_, String>(2)?,
                "bemName": r.get::<_, String>(3)?,
                "contactInfo": r.get::<_, String>(4)?,
                "isActive": r.get::<_, i64>(5)? != 0
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_bem_location(
    State(state): State<AppState>,
    Json(body): Json<CreateBemBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = new_id("bem");
    conn.execute(
        "INSERT INTO app_bem_locations (id, province, city, bem_name, contact_info, is_active) VALUES (?1, ?2, ?3, ?4, ?5, 1)",
        params![id, body.province, body.city, body.bem_name, body.contact_info.unwrap_or_default()],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "bem_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PatchBemBody {
    province: String,
    city: String,
    bem_name: String,
    contact_info: Option<String>,
    is_active: Option<bool>,
}

async fn patch_bem_location(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<PatchBemBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn
        .execute(
            "UPDATE app_bem_locations SET province = ?1, city = ?2, bem_name = ?3, contact_info = ?4, is_active = ?5 WHERE id = ?6",
            params![
                body.province,
                body.city,
                body.bem_name,
                body.contact_info.unwrap_or_default(),
                if body.is_active.unwrap_or(true) { 1 } else { 0 },
                id
            ],
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "bem_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn delete_bem_location(State(state): State<AppState>, Path(id): Path<String>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM app_bem_locations WHERE id = ?1", params![id]).map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "bem_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn get_api_keys(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare("SELECT id, provider, base_url, model_name, api_key_value, is_active FROM app_api_keys ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<Value> = stmt
        .query_map([], |r| {
            let raw_key: String = r.get(4)?;
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "provider": r.get::<_, String>(1)?,
                "baseUrl": r.get::<_, String>(2)?,
                "modelName": r.get::<_, String>(3)?,
                "apiKeyMasked": mask_secret(&raw_key),
                "isActive": r.get::<_, i64>(5)? != 0
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_api_key(
    State(state): State<AppState>,
    Json(body): Json<CreateApiKeyBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = new_id("key");
    conn.execute(
        "INSERT INTO app_api_keys (id, provider, base_url, model_name, api_key_value, is_active) VALUES (?1, ?2, ?3, ?4, ?5, 1)",
        params![id, body.provider, body.base_url, body.model_name, body.api_key_value],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "apikeys_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PatchApiKeyBody {
    provider: String,
    base_url: String,
    model_name: String,
    api_key_value: Option<String>,
    is_active: Option<bool>,
}

async fn patch_api_key(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<PatchApiKeyBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let new_key = body.api_key_value.unwrap_or_default().trim().to_string();
    let affected = if new_key.is_empty() {
        conn.execute(
            "UPDATE app_api_keys SET provider = ?1, base_url = ?2, model_name = ?3, is_active = ?4 WHERE id = ?5",
            params![
                body.provider,
                body.base_url,
                body.model_name,
                if body.is_active.unwrap_or(true) { 1 } else { 0 },
                id
            ],
        )
    } else {
        conn.execute(
            "UPDATE app_api_keys SET provider = ?1, base_url = ?2, model_name = ?3, api_key_value = ?4, is_active = ?5 WHERE id = ?6",
            params![
                body.provider,
                body.base_url,
                body.model_name,
                new_key,
                if body.is_active.unwrap_or(true) { 1 } else { 0 },
                id
            ],
        )
    }
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "apikeys_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn delete_api_key(State(state): State<AppState>, Path(id): Path<String>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM app_api_keys WHERE id = ?1", params![id]).map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "apikeys_updated");
    Ok(Json(json!({ "ok": true })))
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CreateAdBody {
    title: String,
    subtitle: Option<String>,
    badge: Option<String>,
    poster_url: Option<String>,
    target_url: Option<String>,
    cta_label: Option<String>,
}

async fn get_ads(State(state): State<AppState>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let mut stmt = conn
        .prepare("SELECT id, title, subtitle, badge, poster_url, target_url, cta_label, is_active FROM app_ads ORDER BY created_at DESC")
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let list: Vec<Value> = stmt
        .query_map([], |r| {
            Ok(json!({
                "id": r.get::<_, String>(0)?,
                "title": r.get::<_, String>(1)?,
                "subtitle": r.get::<_, String>(2)?,
                "badge": r.get::<_, String>(3)?,
                "posterUrl": r.get::<_, String>(4)?,
                "targetUrl": r.get::<_, String>(5)?,
                "ctaLabel": r.get::<_, String>(6)?,
                "isActive": r.get::<_, i64>(7)? != 0
            }))
        })
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
        .flatten()
        .collect();
    Ok(Json(json!({ "ok": true, "data": list })))
}

async fn create_ad(
    State(state): State<AppState>,
    Json(body): Json<CreateAdBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let id = new_id("ad");
    conn.execute(
        "INSERT INTO app_ads (id, title, subtitle, badge, poster_url, target_url, cta_label, is_active) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, 1)",
        params![
            id,
            body.title,
            body.subtitle.unwrap_or_default(),
            body.badge.unwrap_or_else(|| "PROMO".to_string()),
            body.poster_url.unwrap_or_default(),
            body.target_url.unwrap_or_default(),
            body.cta_label.unwrap_or_else(|| "Lihat Detail".to_string())
        ],
    )
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    notify(&state, "ads_updated");
    Ok(Json(json!({ "ok": true, "id": id })))
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct PatchAdBody {
    title: String,
    subtitle: Option<String>,
    badge: Option<String>,
    poster_url: Option<String>,
    target_url: Option<String>,
    cta_label: Option<String>,
    is_active: Option<bool>,
}

async fn patch_ad(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(body): Json<PatchAdBody>,
) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn
        .execute(
            "UPDATE app_ads SET title = ?1, subtitle = ?2, badge = ?3, poster_url = ?4, target_url = ?5, cta_label = ?6, is_active = ?7 WHERE id = ?8",
            params![
                body.title,
                body.subtitle.unwrap_or_default(),
                body.badge.unwrap_or_else(|| "PROMO".to_string()),
                body.poster_url.unwrap_or_default(),
                body.target_url.unwrap_or_default(),
                body.cta_label.unwrap_or_else(|| "Lihat Detail".to_string()),
                if body.is_active.unwrap_or(true) { 1 } else { 0 },
                id
            ],
        )
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "ads_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn delete_ad(State(state): State<AppState>, Path(id): Path<String>) -> Result<Json<Value>, StatusCode> {
    let conn = state.db.lock().map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let affected = conn.execute("DELETE FROM app_ads WHERE id = ?1", params![id]).map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    drop(conn);
    if affected == 0 { return Err(StatusCode::NOT_FOUND); }
    notify(&state, "ads_updated");
    Ok(Json(json!({ "ok": true })))
}

async fn sse_events(
    State(state): State<AppState>,
) -> Sse<impl Stream<Item = Result<Event, Infallible>>> {
    let rx = state.tx.subscribe();
    let stream = BroadcastStream::new(rx).filter_map(|msg| match msg {
        Ok(payload) => Some(Ok(Event::default().data(payload))),
        Err(_) => None,
    });
    Sse::new(stream).keep_alive(KeepAlive::new().interval(Duration::from_secs(15)).text("ping"))
}

async fn security_headers(
    req: axum::extract::Request,
    next: middleware::Next,
) -> Response {
    let mut res = next.run(req).await;
    let headers = res.headers_mut();
    headers.insert(
        header::X_CONTENT_TYPE_OPTIONS,
        HeaderValue::from_static("nosniff"),
    );
    headers.insert(header::X_FRAME_OPTIONS, HeaderValue::from_static("DENY"));
    headers.insert(
        header::REFERRER_POLICY,
        HeaderValue::from_static("no-referrer"),
    );
    res
}

async fn require_portal_token(
    req: axum::extract::Request,
    next: middleware::Next,
) -> Response {
    let path = req.uri().path();
    if !path.starts_with("/api/portal/") || path == "/api/portal/public-feed" {
        return next.run(req).await;
    }

    let Ok(expected) = std::env::var("RANU_PORTAL_API_TOKEN") else {
        return StatusCode::SERVICE_UNAVAILABLE.into_response();
    };
    if expected.len() < 32 {
        return StatusCode::SERVICE_UNAVAILABLE.into_response();
    }
    let supplied = req
        .headers()
        .get(header::AUTHORIZATION)
        .and_then(|value| value.to_str().ok())
        .and_then(|value| value.strip_prefix("Bearer "));
    if supplied != Some(expected.as_str()) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    next.run(req).await
}

#[tokio::main]
async fn main() {
    let db_path = std::env::var("RANU_SQLITE_PATH")
        .unwrap_or_else(|_| "D:\\open-sipil\\web\\data\\opensipil.sqlite".to_string());
    let conn = Connection::open(&db_path).expect("Failed to open Ranu SQLite database");
    let _ = conn.execute_batch("PRAGMA journal_mode = WAL; PRAGMA busy_timeout = 5000;");
    let _ = conn.execute("ALTER TABLE youth_competitions ADD COLUMN poster_url TEXT", []);
    init_campus_tables(&conn);

    let (tx, _rx) = broadcast::channel::<String>(128);
    let state = AppState {
        db: Arc::new(Mutex::new(conn)),
        tx,
    };

    let allowed_origins = [
        HeaderValue::from_static("http://localhost:5173"),
        HeaderValue::from_static("http://localhost:5174"),
        HeaderValue::from_static("http://localhost:5176"),
    ];
    let cors = CorsLayer::new()
        .allow_origin(allowed_origins)
        .allow_methods([Method::GET, Method::POST, Method::PATCH, Method::PUT, Method::DELETE, Method::OPTIONS])
        .allow_headers(Any);

    let app = Router::new()
        .route("/health", get(health))
        .route("/api/portal/overview", get(get_overview))
        .route("/api/portal/child-reports", get(get_child_reports))
        .route("/api/portal/child-reports/:ref_code", patch(patch_child_report))
        .route("/api/portal/competitions", get(get_competitions).post(create_competition))
        .route("/api/portal/competitions/:id", delete(delete_competition))
        .route("/api/portal/programs", get(get_programs).post(create_program))
        .route("/api/portal/programs/:id/enroll", post(enroll_program))
        .route("/api/portal/programs/:id", delete(delete_program))
        .route("/api/portal/donations", get(get_donations).post(create_donation))
        .route("/api/portal/donations/:id/contribute", post(contribute_donation))
        .route("/api/portal/donations/:id", delete(delete_donation))
        .route("/api/portal/users", get(get_users))
        .route("/api/portal/users/:id", patch(patch_user))
        .route("/api/portal/communities", get(get_communities).post(create_community))
        .route("/api/portal/communities/:id", delete(delete_community))
        .route("/api/portal/ai-logs", get(get_ai_logs))
        .route("/api/portal/system-config", get(get_system_config).put(put_system_config))
        .route("/api/portal/materials", get(get_materials).post(create_material))
        .route("/api/portal/materials/:id", patch(patch_material).delete(delete_material))
        .route("/api/portal/questions", get(get_questions).post(create_question))
        .route("/api/portal/questions/:id", patch(patch_question).delete(delete_question))
        .route("/api/portal/bem-locations", get(get_bem_locations).post(create_bem_location))
        .route("/api/portal/bem-locations/:id", patch(patch_bem_location).delete(delete_bem_location))
        .route("/api/portal/api-keys", get(get_api_keys).post(create_api_key))
        .route("/api/portal/api-keys/:id", patch(patch_api_key).delete(delete_api_key))
        .route("/api/portal/ads", get(get_ads).post(create_ad))
        .route("/api/portal/ads/:id", patch(patch_ad).delete(delete_ad))
        .route("/api/portal/public-feed", get(get_public_feed))
        .route("/api/portal/events", get(sse_events))
        .layer(middleware::from_fn(require_portal_token))
        .layer(middleware::from_fn(security_headers))
        .layer(cors)
        .with_state(state);

    let port = std::env::var("RANU_PORT")
        .ok()
        .and_then(|value| value.parse::<u16>().ok())
        .unwrap_or(5175);
    let listener = tokio::net::TcpListener::bind(("0.0.0.0", port))
        .await
        .unwrap();
    println!("Ranu Portal Rust (Axum) API listening on http://localhost:{port}");
    axum::serve(listener, app).await.unwrap();
}
