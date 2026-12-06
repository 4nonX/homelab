"""Apply colors, logo, page title and board.css to the homarr board "home"."""
import base64, os
from hapi import call

LOGO = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect x="2.5" y="7.5" width="27" height="17" rx="2.5" fill="none" stroke="#c2a061" stroke-width="2"/><g fill="#c2a061"><circle cx="9" cy="13" r="2"/><circle cx="16" cy="13" r="2"/><circle cx="23" cy="13" r="2"/><circle cx="9" cy="19" r="2"/><circle cx="16" cy="19" r="2"/></g><circle cx="23" cy="19" r="2.4" fill="#5e9c8f"/></svg>"""
logo = "data:image/svg+xml;base64," + base64.b64encode(LOGO.encode()).decode()
css = open(os.path.join(os.path.dirname(__file__), "board.css"), encoding="utf-8").read()

b = call("board.getBoardByName", {"name": "home"})
call("board.savePartialBoardSettings", {
    "id": b["id"], "pageTitle": "Home", "metaTitle": "Home", "primaryColor": "#5E9C8F", "secondaryColor": "#C2A061",
    "opacity": 88, "itemRadius": "sm", "logoImageUrl": logo, "faviconImageUrl": logo, "customCss": css,
}, mutation=True)
print("style applied")
