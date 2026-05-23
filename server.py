#!/usr/bin/env python3
"""MCP Server for image text extraction using Apple Vision OCR (macOS native, offline)."""

import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Optional

SCRIPT_DIR = Path(__file__).parent
OCR_BIN = str(SCRIPT_DIR / "ocr")
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".gif", ".webp", ".bmp", ".tiff"}
SERVER_NAME = "apple-ocr"
SERVER_VERSION = "3.0.0"


def log(msg: str) -> None:
    print(f"[{SERVER_NAME}] {msg}", file=sys.stderr, flush=True)


def send_rpc(data: dict) -> None:
    line = json.dumps(data, ensure_ascii=False)
    sys.stdout.write(line + "\n")
    sys.stdout.flush()
    log(f"sent: {line[:200]}")


def ocr_image(path: str, lang: str = "zh-Hans") -> str:
    """Run Apple Vision OCR on an image, return extracted text."""
    result = subprocess.run(
        [OCR_BIN, path, lang],
        capture_output=True, text=True, timeout=120
    )
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"OCR exited with code {result.returncode}")
    return result.stdout.strip()


TOOLS = [
    {
        "name": "read_image_text",
        "description": "Extract text/OCR from a local image file using Apple Vision (macOS native). Works offline, no API key needed. Supports Chinese, English, and more.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "path": {
                    "type": "string",
                    "description": "Absolute path to the image file (.jpg, .png, etc.)",
                },
                "lang": {
                    "type": "string",
                    "description": "Primary language for OCR: zh-Hans (Chinese), en (English), ja (Japanese), etc. Default: zh-Hans.",
                },
            },
            "required": ["path"],
        },
    }
]


def handle_request(req: dict) -> Optional[dict]:
    req_id = req.get("id")
    method = req.get("method", "")
    params = req.get("params", {})

    log(f"received method={method} id={req_id}")

    if method == "initialize":
        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "result": {
                "protocolVersion": "2024-11-05",
                "capabilities": {"tools": {}},
                "serverInfo": {"name": SERVER_NAME, "version": SERVER_VERSION},
            },
        }

    if method in ("notifications/initialized", "notifications/cancelled"):
        return None

    if method == "tools/list":
        return {"jsonrpc": "2.0", "id": req_id, "result": {"tools": TOOLS}}

    if method == "tools/call":
        tool_name = params.get("name", "")
        arguments = params.get("arguments", {})

        if tool_name != "read_image_text":
            return {
                "jsonrpc": "2.0", "id": req_id,
                "error": {"code": -32601, "message": f"Unknown tool: {tool_name}"},
            }

        path = arguments.get("path", "")
        lang = arguments.get("lang", "zh-Hans")

        if not os.path.isfile(path):
            return {
                "jsonrpc": "2.0", "id": req_id,
                "result": {"content": [{"type": "text", "text": f"Error: file not found: {path}"}]},
            }

        ext = Path(path).suffix.lower()
        if ext not in IMAGE_EXTS:
            return {
                "jsonrpc": "2.0", "id": req_id,
                "result": {"content": [{"type": "text", "text": f"Error: unsupported format: {ext}"}]},
            }

        try:
            log(f"running OCR on {path} (lang={lang})")
            text = ocr_image(path, lang)
            log(f"got {len(text)} chars")
            return {
                "jsonrpc": "2.0", "id": req_id,
                "result": {"content": [{"type": "text", "text": text or "(no text detected)"}]},
            }
        except Exception as e:
            log(f"error: {e}")
            return {
                "jsonrpc": "2.0", "id": req_id,
                "result": {"content": [{"type": "text", "text": f"Error: {e}"}]},
            }

    if method == "resources/list":
        return {"jsonrpc": "2.0", "id": req_id, "result": {"resources": []}}

    if method == "prompts/list":
        return {"jsonrpc": "2.0", "id": req_id, "result": {"prompts": []}}

    log(f"unknown method: {method}")
    return {
        "jsonrpc": "2.0", "id": req_id,
        "error": {"code": -32601, "message": f"Method not found: {method}"},
    }


def main() -> None:
    log(f"starting {SERVER_NAME} v{SERVER_VERSION}")
    if not os.path.exists(OCR_BIN):
        log(f"WARNING: OCR binary not found at {OCR_BIN}")
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError as e:
            log(f"invalid json: {e}")
            continue
        resp = handle_request(req)
        if resp is not None:
            send_rpc(resp)


if __name__ == "__main__":
    main()
