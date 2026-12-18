# Dashboard Layout Specification (5 pages, 16:9, 1280 x 720)

**Design rules:** theme = `nirvaana_theme.json` · background `#F6F7F5` with white rounded cards · max 6 colours ·
one message per page · titles written as *insights*, not labels (use the `Headline Insight` measure) ·
KPI cards top-left → detail bottom-right (Z-pattern) · no 3D, no pies with >4 slices, no gradients.

**Global slicers (sync across pages):** Month (dim_date[month_short], sorted by year_month_sort) · Platform · Product Category · City Tier.
**Navigation:** a left rail of 5 buttons (Insert > Buttons > Navigator > Page navigator). Add a "Reset filters" bookmark button.

---
## Page 1 - Executive Summary ("Are we making money?")
| Zone | Visual | Fields |
|---|---|---|
| Top row (6 cards) | KPI cards | Spend (Display), Net Revenue (Display), Platform ROAS, **Net ROAS** (with MoM change as subtitle), Cost per Delivered Order, Profit After Ads (Display) |
| Left-centre | Line + column combo | X = month; columns = Spend; line = Net ROAS (True); add constant line = Break-even ROAS |
| Right-centre | Clustered bar | Platform vs Platform ROAS and Net ROAS (shows the RTO leakage) |
| Bottom | Text box + Headline Insight card | "So what?" in plain English |

## Page 2 - Campaign Scorecard ("What do we scale, fix, cut?")
- **Scatter:** X = Spend, Y = Contribution Efficiency, size = Orders, legend/colour = Campaign Status (use `Status Colour`). Draw a constant line at Y = 1.0. *This is your hero chart.*
- **Matrix/table:** campaign name, platform, Spend, Platform ROAS, Net ROAS, CPA, RTO Rate, Profit After Ads, Campaign Status (conditional icons/background). Sort by Contribution Efficiency ascending.
- **Donut/stacked bar (3 slices max):** spend share by Campaign Status.
- Tooltip page: mini trend of Net ROAS by month for the hovered campaign (Report page tooltip).

## Page 3 - Geography & RTO ("Where does cheap traffic turn expensive?")
- **Filled/bubble map** (India) by city: size = Spend, colour = RTO Rate. (If the map is blank, enable Map visuals in Options > Security and set city location data category to City.)
- **Bar:** Cost per Delivered Order by city, sorted.
- **Clustered column by City Tier:** CPC vs Cost per Delivered Order (shows Tier-2 cheap clicks vanish).
- **100% stacked bar:** COD vs Prepaid share by platform.

## Page 4 - Festive & Seasonality ("When should we spend?")
- **Line:** daily Spend (or 7D Net ROAS) with event bands - add `event_name` to tooltips; shade festive periods via a secondary column series on `is_festive_period`.
- **Bar:** event_name vs CPC and Platform ROAS (Diwali, Navratri/BBD, Republic Day, Black Friday...).
- **KPI pair:** Festive Spend Uplift %, Salary Week CVR vs Other Weeks CVR.
- **Heatmap matrix:** day_name x fiscal week, value = CVR.

## Page 5 - Budget & Recommendations ("What should we do next month?")
- **Budget vs Actual:** clustered column per platform-month (Planned Spend vs Spend) + Budget Utilisation % with red flag > 110%.
- **What-if panel:** two slicers (Realloc % Table, Marginal Factor Table) + cards: Rupees Reallocated, Estimated Profit Gain, Simulated Profit After Ads, Profit Uplift %.
- **Recommendation boxes (text):** 3-4 numbered actions with the ₹ impact. Example format:
  1. *Pause X, Y, Z (Cut)* → frees ₹__ L.   2. *Scale A, B (Scale)* → expected +₹__ L profit.
  3. *Cap Tier-2 COD / add prepaid incentive* → cuts RTO from __% to __%.   4. *Refresh creatives for MT-002* → recovers ROAS.

## Polish checklist (what makes recruiters stop scrolling)
- [ ] Every page title is an insight sentence  - [ ] Consistent number formats (₹ L / Cr, 0.00x, 0.0%)
- [ ] Status colours identical on all pages    - [ ] Tooltips on every chart  - [ ] Alt text on visuals
- [ ] Hide all key/ID columns from report view - [ ] Folder the measures into display folders (Base / Ratios / Headline / Budget / What-if)
- [ ] Test on Phone layout (View > Phone layout) for page 1 - [ ] Page loads in < 3 s (check Performance Analyzer)
